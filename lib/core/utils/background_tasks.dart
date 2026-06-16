/// {@template background_tasks_file}
/// Manages background operations like periodic reports and expiry checks.
///
/// Layer: **Infrastructure / Core** — This file hooks into the operating 
/// system's background task scheduling (via Workmanager) and invokes domain/data logic.
///
/// Responsibilities:
///   - Define the Workmanager callback dispatcher for background execution.
///   - Execute periodic tasks (e.g., expiry check, daily reports) outside the app's UI lifecycle.
///   - Provide a manager class to initialize and register these tasks.
///
/// Relationships:
///   - Calls into [StockEntryRepository], [AlertsRepository], and [ReportUseCases] 
///     to execute the actual business logic during the background window.
/// {@endtemplate}

import 'package:workmanager/workmanager.dart';
import 'package:inventori/data/repositories/stock_entry_repository.dart';
import 'package:inventori/data/repositories/alerts_repository.dart';
import 'package:inventori/data/models/alert_model.dart';
import 'package:inventori/domain/usecases/report_usecases.dart';

/// The callback dispatcher used by Workmanager to execute background tasks.
///
/// This must be a top-level function or static method. It acts as the entry point
/// for the background isolate spun up by the OS.
/// 
/// Returns: Nothing directly.
/// 
/// NOTE: Since this runs in a separate isolate, it must re-initialize any 
/// required dependencies (like databases or DI containers) if they aren't handled 
/// natively by the invoked repositories.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      // Route the task string to the appropriate local function.
      if (task == 'expiryCheckTask') {
        await _runExpiryCheck();
      } else if (task == 'dailyReportTask') {
        await _runDailyReport();
      }
      return Future.value(true);
    } catch (err) {
      // Returning false tells Workmanager the task failed and might need a retry.
      return Future.value(false);
    }
  });
}

/// Runs the daily expiry check background logic.
///
/// Scans the database for stock entries that are expiring within the next 30 days
/// and generates an [AlertModel] for each one to notify the user.
///
/// Returns: A [Future] that completes when the operation is done.
/// 
/// Throws: Can throw database-related exceptions which are caught by the dispatcher.
Future<void> _runExpiryCheck() async {
  final stockRepo = StockEntryRepository();
  final alertsRepo = AlertsRepository();

  // Check for items expiring within a hardcoded 30-day window.
  final expiringItems = await stockRepo.getExpiringEntries(30);

  for (var item in expiringItems) {
    // Generate an alert message for the user regarding the expiring stock.
    final alert = AlertModel(
      type: 'expiry',
      productId: item.productId,
      message:
          'A stock entry for product ${item.productId} is expiring on ${item.expiryDate}.',
      createdAt: DateTime.now().toIso8601String(),
    );
    // Ideally check if an alert for this specific entry already exists
    // For simplicity, we just insert. In production, add a unique constraint or check.
    // We insert it unconditionally here, assuming SQLite handles duplicates.
    await alertsRepo.insertAlert(alert);
  }
}

/// Runs the daily sales/inventory report generation in the background.
///
/// Uses [ReportUseCases] to compile a report for the previous day's activities.
///
/// Returns: A [Future] that completes when the report is generated.
///
/// Throws: Can throw database or file-system exceptions if generation fails.
Future<void> _runDailyReport() async {
  final reportUseCases = ReportUseCases();
  // Generate report for yesterday to ensure full day capture
  // We subtract 1 day and slice to get the 'YYYY-MM-DD' format.
  final yesterday = DateTime.now()
      .subtract(const Duration(days: 1))
      .toIso8601String()
      .substring(0, 10);
  await reportUseCases.generateDailyReport(yesterday);
}

/// {@template background_task_manager}
/// Manages background tasks using Workmanager.
///
/// Pattern: Static utility class.
///
/// Responsibilities:
///   - Initialize the Workmanager plugin.
///   - Register specific periodic tasks with the OS scheduler.
///   - Trigger fallback operations if background scheduling proves unreliable.
///
/// What it does NOT do:
///   - It does not contain the business logic of the tasks themselves; it only orchestrates them.
/// {@endtemplate}
class BackgroundTaskManager {
  /// Initializes the background task manager.
  ///
  /// Registers the [callbackDispatcher] with Workmanager so the OS knows 
  /// what code to execute when a scheduled task fires.
  ///
  /// Returns: A [Future] that completes when initialization is done.
  /// 
  /// NOTE: This must be called early in the app lifecycle, typically in `main()`.
  static Future<void> initialize() async {
    await Workmanager().initialize(callbackDispatcher);
  }

  /// Registers all periodic tasks, such as expiry checks and daily reports.
  ///
  /// Tells the OS to run these tasks every 24 hours. The exact execution time 
  /// is subject to OS battery optimizations and constraints.
  ///
  /// Returns: void.
  static void registerPeriodicTasks() {
    Workmanager().registerPeriodicTask(
      'expiry_check_id',
      'expiryCheckTask',
      // Schedule to run approximately once a day.
      frequency: const Duration(hours: 24),
    );

    Workmanager().registerPeriodicTask(
      'daily_report_id',
      'dailyReportTask',
      // Schedule to run approximately once a day.
      frequency: const Duration(hours: 24),
    );
  }

  /// Runs fallback tasks on app startup in case background tasks were killed by the OS.
  ///
  /// Background processing on mobile can be unreliable. This acts as a safety net 
  /// to run critical daily operations synchronously at startup if they were missed.
  ///
  /// Returns: A [Future] that completes when the fallbacks finish running.
  static Future<void> runStartupFallbacks() async {
    // Just blindly run the daily report for yesterday on startup just in case it was missed
    // SQLite INSERT OR REPLACE will handle duplicates safely
    await _runDailyReport();
  }
}
