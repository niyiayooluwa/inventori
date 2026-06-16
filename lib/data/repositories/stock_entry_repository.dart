import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/stock_entry_model.dart';

/// A repository class that handles data operations related to stock entries.
///
/// Pattern: **Repository**
///
/// What it manages:
///   - CRUD operations exclusively for the `stock_entries` table.
///
/// What it does NOT do:
///   - Update product stock quantities directly (that belongs in a transactional UseCase).
///   - Hold UI or app state.
///
/// Gotchas:
///   - Simple inserts do not wrap transactions. For consistent inventory ledger
///     updates, UseCases should manage transactions over the database.
class StockEntryRepository {
  /// The local database instance used for executing queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Inserts a new stock entry into the database.
  ///
  /// Takes a [StockEntryModel] representing the new stock entry.
  /// Basic insert operation. (Actual workflow should use transactions via UseCases).
  ///
  /// [param] entry The stock entry data model to be persisted.
  ///
  /// Returns:
  ///   A [Future] completing with the newly inserted row ID as an integer.
  ///
  /// Throws:
  ///   Can throw an exception if the insert violates foreign key constraints (e.g. invalid product ID).
  ///
  /// NOTE: This only inserts a log entry. It does not update the `products` table's current quantity.
  ///
  /// Example:
  /// ```dart
  /// final id = await repo.insertStockEntry(myEntry);
  /// ```
  Future<int> insertStockEntry(StockEntryModel entry) async {
    // Await the database connection.
    final db = await _dbHelper.database;
    // Map the model and execute the raw SQLite insert.
    return await db.insert('stock_entries', entry.toMap());
  }

  /// Retrieves a list of stock entries associated with a specific product.
  ///
  /// Queries the database for all records matching the given product ID, ordering
  /// them chronologically with the newest first.
  ///
  /// [param] productId The unique integer ID of the product whose entries are to be fetched.
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [StockEntryModel]s, or an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<StockEntryModel>> getStockEntriesForProduct(int productId) async {
    final db = await _dbHelper.database;
    // Query entries, filtering by product and sorting by date descending so the newest are at the top.
    final List<Map<String, dynamic>> maps = await db.query(
      'stock_entries',
      where: 'product_id = ?',
      whereArgs: [productId],
      orderBy: 'recorded_at DESC',
    );

    // Map raw SQLite dictionaries into strongly typed models.
    return List.generate(maps.length, (i) {
      return StockEntryModel.fromMap(maps[i]);
    });
  }

  /// Retrieves a list of stock entries that are expiring within a certain number of days.
  ///
  /// Useful for displaying warning alerts or generating reports on items nearing expiration.
  ///
  /// [param] daysWarning The number of days from today within which the items will expire.
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [StockEntryModel]s that fall into the expiration window.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// NOTE: This uses string comparison for dates since SQLite handles ISO 8601 strings correctly.
  Future<List<StockEntryModel>> getExpiringEntries(int daysWarning) async {
    final db = await _dbHelper.database;
    final now = DateTime.now();
    // Calculate the threshold date by adding the warning duration and taking only the YYYY-MM-DD part.
    final thresholdDate = now.add(Duration(days: daysWarning)).toIso8601String().substring(0, 10);
    final today = now.toIso8601String().substring(0, 10);

    // SQLite can directly compare ISO-8601 date strings.
    // This allows us to use BETWEEN for filtering dates efficiently.
    final List<Map<String, dynamic>> maps = await db.query(
      'stock_entries',
      where: 'expiry_date IS NOT NULL AND expiry_date BETWEEN ? AND ?',
      whereArgs: [today, thresholdDate],
    );

    // Map raw SQLite dictionaries into strongly typed models.
    return List.generate(maps.length, (i) {
      return StockEntryModel.fromMap(maps[i]);
    });
  }
}
