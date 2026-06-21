/// {@template sales_repository}
/// Handles local database operations for sales and sale line items.
///
/// Layer: **Data** (Repository)
/// 
/// Responsibilities:
///   - Persist completed sales and their corresponding line items.
///   - Retrieve historical sales by date or by user.
///   - Fetch line items associated with a specific sale.
///
/// Relationships:
///   - Depends on `DatabaseHelper` to interact with SQLite.
///   - Returns `SaleModel` and `SaleLineItemModel` objects.
/// {@endtemplate}

import 'package:sqflite/sqflite.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/sale_line_item_model.dart';

/// A repository class that handles data operations related to sales.
///
/// Pattern: **Repository**
///
/// What it manages:
///   - CRUD operations for the `sales` and `sale_line_items` tables.
///
/// What it does NOT do:
///   - Deduct product inventory counts (that is handled by a UseCase coordinating multiple repos).
///
/// Gotchas:
///   - Methods taking `Transaction? txn` should be used inside a UseCase transaction block
///     to guarantee data consistency when a sale is recorded alongside stock updates.
class SalesRepository {
  /// The local database instance used for executing queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Inserts a new sale header into the database.
  ///
  /// Used as part of recording a full sale transaction.
  ///
  /// [param] sale The sale header model to persist.
  /// [param] txn Optional database transaction. Usually provided by the coordinating UseCase.
  ///
  /// Returns:
  ///   A [Future] completing with the newly inserted row ID.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// NOTE: This only inserts the header. You must also insert the corresponding line items.
  ///
  /// Example:
  /// ```dart
  /// final saleId = await repo.insertSale(mySale, txn);
  /// ```
  Future<int> insertSale(SaleModel sale, Transaction? txn) async {
    // Use the provided transaction if available, otherwise get the main db connection.
    final db = txn ?? await _dbHelper.database;
    return await db.insert('sales', sale.toMap());
  }

  /// Inserts a new sale line item into the database.
  ///
  /// Links an individual product sold to the parent sale header.
  ///
  /// [param] item The sale line item model to persist.
  /// [param] txn Optional database transaction.
  ///
  /// Returns:
  ///   A [Future] completing with the ID of the newly inserted row.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> insertSaleLineItem(SaleLineItemModel item, Transaction? txn) async {
    final db = txn ?? await _dbHelper.database;
    return await db.insert('sale_line_items', item.toMap());
  }

  /// Retrieves a list of sales recorded on a specific day.
  ///
  /// Used for generating daily summaries and view history logs.
  ///
  /// [param] dateIsoString The date string (e.g. `YYYY-MM-DD`) to filter the sales.
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [SaleModel]s, ordered by
  ///   `recorded_at` in descending order.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<SaleModel>> getSalesForDay(String dateIsoString) async {
    final db = await _dbHelper.database;
    // Filtering using SQLite's date() function against the ISO timestamp.
    final List<Map<String, dynamic>> maps = await db.query(
      'sales',
      where: 'date(recorded_at) = ?',
      whereArgs: [dateIsoString],
      orderBy: 'recorded_at DESC',
    );

    return List.generate(maps.length, (i) {
      return SaleModel.fromMap(maps[i]);
    });
  }

  /// Retrieves a list of sales recorded between two specific dates (inclusive).
  ///
  /// [param] startIsoString The start date string (e.g. `YYYY-MM-DD`).
  /// [param] endIsoString The end date string (e.g. `YYYY-MM-DD`).
  Future<List<SaleModel>> getSalesBetweenDates(String startIsoString, String endIsoString) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'sales',
      where: 'date(recorded_at) >= date(?) AND date(recorded_at) <= date(?)',
      whereArgs: [startIsoString, endIsoString],
      orderBy: 'recorded_at DESC',
    );

    return List.generate(maps.length, (i) {
      return SaleModel.fromMap(maps[i]);
    });
  }

  /// Retrieves a list of line items associated with a specific sale.
  ///
  /// [param] saleId The integer ID of the parent sale header.
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [SaleLineItemModel]s belonging to the sale.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<SaleLineItemModel>> getLineItemsForSale(int saleId) async {
    final db = await _dbHelper.database;
    // Fetch all children associated with this sale ID.
    final List<Map<String, dynamic>> maps = await db.query(
      'sale_line_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );

    return List.generate(maps.length, (i) {
      return SaleLineItemModel.fromMap(maps[i]);
    });
  }

  /// Retrieves a list of sales recorded by a specific user.
  ///
  /// Useful for viewing cashier performance or audit logs.
  ///
  /// [param] userId The integer ID of the user who recorded the sales.
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [SaleModel]s, ordered by
  ///   `recorded_at` in descending order.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<SaleModel>> getSalesByUser(int userId) async {
    final db = await _dbHelper.database;
    // Filter sales by the recorder's ID.
    final List<Map<String, dynamic>> maps = await db.query(
      'sales',
      where: 'recorded_by = ?',
      whereArgs: [userId],
      orderBy: 'recorded_at DESC',
    );

    return List.generate(maps.length, (i) {
      return SaleModel.fromMap(maps[i]);
    });
  }
}
