/// {@template report_usecases}
/// A collection of use cases related to generating and managing reports.
///
/// Layer: **Domain** — Encapsulates the business logic for calculating reporting metrics.
/// (Note: In a stricter architecture, this would use a Repository interface rather
/// than depending on [DatabaseHelper] directly, but it acts as a combined domain/data layer).
///
/// Responsibilities:
///   - Aggregate sales data by specific time periods (e.g., daily).
///   - Calculate totals (sales, cost, profit) from raw transactions.
///   - Persist the calculated [ReportModel] to the database for future retrieval.
///
/// What it does NOT do:
///   - It does not schedule these reports automatically (handled by background workers
///     or UI triggers).
///   - Does not render UI.
/// {@endtemplate}
import 'package:sqflite/sqflite.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/report_model.dart';

class ReportUseCases {
  /// The database helper used to execute SQLite queries.
  /// 
  /// Instantiated directly here. In a more modular setup, this could be injected.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Generates a daily sales report for a specific date and saves it.
  ///
  /// This method queries all sales recorded on the given date, calculates the total sales,
  /// total cost, and gross profit by summing them up in memory, and then inserts 
  /// the summarized [ReportModel] into the 'daily_reports' database table.
  ///
  /// [param] dateIsoString The target date string in 'YYYY-MM-DD' format.
  ///
  /// Returns: void. Side-effect is writing a row to the `daily_reports` table.
  ///
  /// Throws: [DatabaseException] if the SQLite query or insertion fails.
  ///
  /// NOTE: It uses `ConflictAlgorithm.replace`, so generating a report for a date
  /// that already has a report will safely overwrite the old one, keeping the data fresh.
  Future<void> generateDailyReport(String dateIsoString) async {
    // Await the db instance to perform queries.
    final db = await _dbHelper.database;
    
    // dateIsoString should be 'YYYY-MM-DD'
    // Querying SQLite using its built-in `date()` function to strip time components
    // from the `recorded_at` ISO 8601 strings in the database.
    final List<Map<String, dynamic>> sales = await db.query(
      'sales',
      where: 'date(recorded_at) = ?',
      whereArgs: [dateIsoString],
    );

    int totalSales = 0;
    int totalCost = 0;
    int grossProfit = 0;

    // Loop through all matched sales to aggregate totals.
    // This is done in memory. For larger datasets, computing this in SQL via SUM()
    // would be more performant, but doing it here is fine for small daily batches.
    for (var sale in sales) {
      totalSales += sale['total_amount'] as int;
      totalCost += sale['total_cost'] as int;
      grossProfit += sale['profit'] as int;
    }

    final report = ReportModel(
      reportDate: dateIsoString,
      totalSales: totalSales,
      totalCost: totalCost,
      grossProfit: grossProfit,
      transactionCount: sales.length,
      generatedAt: DateTime.now().toIso8601String(),
    );

    // Persist the calculated report. If a report for this date already exists
    // (assuming report_date is unique), it gets replaced to reflect the latest numbers.
    await db.insert('daily_reports', report.toMapDaily(), conflictAlgorithm: ConflictAlgorithm.replace);
  }
}
