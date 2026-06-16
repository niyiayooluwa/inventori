/// {@template reports_repository}
/// Handles local database operations for summary reports.
///
/// Layer: **Data** (Repository)
/// 
/// Responsibilities:
///   - Persist aggregated daily, weekly, and monthly sales/profit reports.
///   - Retrieve historical reports for dashboard charting and analysis.
///
/// Relationships:
///   - Depends on `DatabaseHelper` to interact with SQLite.
///   - Returns `ReportModel` objects for use by domain UseCases or presentation controllers.
/// {@endtemplate}

import 'package:sqflite/sqflite.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/report_model.dart';

/// A repository class that handles data operations related to reports.
///
/// Pattern: **Repository**
///
/// What it manages:
///   - CRUD operations for `daily_reports`, `weekly_reports`, and `monthly_reports` tables.
///
/// What it does NOT do:
///   - Compute the aggregations (the calculation logic should reside in UseCases or database triggers).
///   - Hold UI or app state.
///
/// Gotchas:
///   - Inserts use `ConflictAlgorithm.replace` to gracefully update existing reports for a given period.
class ReportsRepository {
  /// The local database instance used for executing queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Inserts a new daily report or replaces an existing one.
  ///
  /// Used when closing the day or refreshing daily stats.
  ///
  /// [param] report The aggregated report model to persist.
  /// [param] txn Optional database transaction to execute within. If null, a default connection is used.
  ///
  /// Returns:
  ///   A [Future] completing with the ID of the inserted or replaced row.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// NOTE: We use replace here so running the report aggregation multiple times on the same
  /// day just updates the existing record.
  ///
  /// Example:
  /// ```dart
  /// await repo.insertDailyReport(todayReport);
  /// ```
  Future<int> insertDailyReport(ReportModel report, [Transaction? txn]) async {
    // Use the provided transaction if available, otherwise get the main db connection.
    final db = txn ?? await _dbHelper.database;
    // Replace conflict strategy ensures idempotent report generation.
    return await db.insert('daily_reports', report.toMapDaily(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Retrieves a list of all daily reports.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [ReportModel]s, ordered by
  ///   `report_date` in descending order (newest first), or an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<ReportModel>> getDailyReports() async {
    final db = await _dbHelper.database;
    // Fetch all records, sorted descending by date for chronological display.
    final List<Map<String, dynamic>> maps = await db.query(
      'daily_reports',
      orderBy: 'report_date DESC',
    );

    return List.generate(maps.length, (i) {
      return ReportModel.fromMapDaily(maps[i]);
    });
  }

  /// Inserts a new weekly report or replaces an existing one.
  ///
  /// [param] report The aggregated report model to persist.
  /// [param] txn Optional database transaction to execute within.
  ///
  /// Returns:
  ///   A [Future] completing with the ID of the inserted or replaced row.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> insertWeeklyReport(ReportModel report, [Transaction? txn]) async {
    final db = txn ?? await _dbHelper.database;
    // Replace conflict strategy ensures idempotent report generation.
    return await db.insert('weekly_reports', report.toMapWeekly(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Retrieves a list of all weekly reports.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [ReportModel]s, ordered by
  ///   `week_start` in descending order, or an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<ReportModel>> getWeeklyReports() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'weekly_reports',
      orderBy: 'week_start DESC',
    );

    return List.generate(maps.length, (i) {
      return ReportModel.fromMapWeekly(maps[i]);
    });
  }

  /// Inserts a new monthly report or replaces an existing one.
  ///
  /// [param] report The aggregated report model to persist.
  /// [param] txn Optional database transaction to execute within.
  ///
  /// Returns:
  ///   A [Future] completing with the ID of the inserted or replaced row.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> insertMonthlyReport(ReportModel report, [Transaction? txn]) async {
    final db = txn ?? await _dbHelper.database;
    // Replace conflict strategy ensures idempotent report generation.
    return await db.insert('monthly_reports', report.toMapMonthly(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Retrieves a list of all monthly reports.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [ReportModel]s, ordered by
  ///   `month_start` in descending order, or an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<ReportModel>> getMonthlyReports() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'monthly_reports',
      orderBy: 'month_start DESC',
    );

    return List.generate(maps.length, (i) {
      return ReportModel.fromMapMonthly(maps[i]);
    });
  }
}
