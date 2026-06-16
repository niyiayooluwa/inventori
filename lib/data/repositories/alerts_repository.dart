/// {@template alerts_repository}
/// Handles local database operations for system alerts.
///
/// Layer: **Data** (Repository)
/// 
/// Responsibilities:
///   - Persist system alerts (e.g. low stock, expiry) to the local SQLite database.
///   - Retrieve unread or all alerts.
///   - Manage the read status and deletion of alerts.
///
/// Relationships:
///   - Depends on `DatabaseHelper` to interact with SQLite.
///   - Returns `AlertModel` objects for use by domain UseCases.
/// {@endtemplate}

import 'package:sqflite/sqflite.dart';
import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/alert_model.dart';

/// A repository class that handles data operations related to alerts.
///
/// Pattern: **Repository**
///
/// What it manages:
///   - CRUD operations exclusively for the `alerts` table.
///
/// What it does NOT do:
///   - Run background tasks to generate the alerts (that logic belongs to an Automation Engine).
///   - Hold UI or app state.
///
/// Gotchas:
///   - Inserting an alert can optionally participate in an active transaction using the `txn` argument.
class AlertsRepository {
  /// The local database instance used for executing queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Inserts a new alert into the database.
  ///
  /// [param] alert The alert data model to persist.
  /// [param] txn Optional database transaction to execute within. If null, a default connection is used.
  ///
  /// Returns:
  ///   A [Future] completing with the ID of the newly inserted row.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// Example:
  /// ```dart
  /// final id = await repo.insertAlert(newAlert);
  /// ```
  Future<int> insertAlert(AlertModel alert, [Transaction? txn]) async {
    // Use the provided transaction if available, otherwise get the main db connection.
    final db = txn ?? await _dbHelper.database;
    return await db.insert('alerts', alert.toMap());
  }

  /// Retrieves a list of unread alerts.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [AlertModel]s where `is_read` is 0,
  ///   ordered by `created_at` in descending order (newest first). Returns an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<AlertModel>> getUnreadAlerts() async {
    final db = await _dbHelper.database;
    // Filter by is_read = 0 to get only unread notifications.
    final List<Map<String, dynamic>> maps = await db.query(
      'alerts',
      where: 'is_read = ?',
      whereArgs: [0],
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return AlertModel.fromMap(maps[i]);
    });
  }

  /// Retrieves a list of all alerts.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of all [AlertModel]s, ordered by
  ///   `created_at` in descending order.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<AlertModel>> getAllAlerts() async {
    final db = await _dbHelper.database;
    // Query all records without filtering.
    final List<Map<String, dynamic>> maps = await db.query(
      'alerts',
      orderBy: 'created_at DESC',
    );

    return List.generate(maps.length, (i) {
      return AlertModel.fromMap(maps[i]);
    });
  }

  /// Marks a specific alert as read.
  ///
  /// [param] id The integer ID of the alert to mark as read.
  ///
  /// Returns:
  ///   A [Future] completing with the number of rows affected.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// NOTE: This only updates the `is_read` column to 1, rather than updating the entire record.
  Future<int> markAsRead(int id) async {
    final db = await _dbHelper.database;
    // Partially update the row, setting is_read = 1.
    return await db.update(
      'alerts',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Deletes a specific alert from the database.
  ///
  /// [param] id The integer ID of the alert to delete.
  ///
  /// Returns:
  ///   A [Future] completing with the number of rows affected.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> deleteAlert(int id) async {
    final db = await _dbHelper.database;
    // Permanently remove the alert row.
    return await db.delete(
      'alerts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
