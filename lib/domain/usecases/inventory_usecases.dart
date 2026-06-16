import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/stock_entry_model.dart';
import 'package:inventori/data/models/product_model.dart';

class InventoryUseCases {
  /// The database helper used to execute SQLite queries.
  /// 
  /// Instantiated directly here. In a more modular setup, this could be injected.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Adds new stock for a specific product and updates its quantity.
  ///
  /// This workflow performs several actions atomically within a single SQLite transaction:
  /// 1. Inserts a new [StockEntryModel] into the database.
  /// 2. Fetches the current product details and updates its quantity and cost price.
  /// 3. Dismisses any existing 'low_stock' alerts if the new quantity exceeds the threshold.
  ///
  /// [param] productId The ID of the product receiving stock.
  /// [param] quantityAdded The amount of stock being added. Must be positive.
  /// [param] costPerUnit The cost of each added unit in integer format (e.g., kobo/cents).
  /// [param] expiryDate Optional. The expiration date for perishable goods.
  /// [param] recordedBy The ID of the user (e.g., owner or attendant) performing the action.
  ///
  /// Returns: `true` if the transaction completes successfully and is committed; 
  ///          `false` if an error occurs and the transaction rolls back.
  ///
  /// Throws: Nothing directly — exceptions are caught and false is returned.
  ///
  /// NOTE: The transaction automatically rolls back if any exception is thrown
  ///       inside the `txn` block, ensuring no partial data is written (e.g.,
  ///       a stock entry without a corresponding product quantity update).
  Future<bool> addStock({
    required int productId,
    required double quantityAdded,
    required int costPerUnit,
    String? expiryDate,
    required int recordedBy,
  }) async {
    final db = await _dbHelper.database;
    
    try {
      // Use a transaction so that if any step fails, the entire operation is reverted.
      await db.transaction((txn) async {
        // 1. Insert Stock Entry
        // Records the historical transaction of adding stock.
        final entry = StockEntryModel(
          productId: productId,
          quantityAdded: quantityAdded,
          costPerUnit: costPerUnit,
          expiryDate: expiryDate,
          recordedBy: recordedBy,
          recordedAt: DateTime.now().toIso8601String(),
        );
        await txn.insert('stock_entries', entry.toMap());

        // 2. Fetch Product & Update Quantity
        // We must know the current quantity to add to it.
        final List<Map<String, dynamic>> maps = await txn.query(
          'products',
          where: 'id = ?',
          whereArgs: [productId],
        );
        
        if (maps.isEmpty) {
          // Throwing here will abort the transaction block.
          throw Exception('Product not found');
        }
        
        final product = ProductModel.fromMap(maps.first);
        final newQty = product.currentQty + quantityAdded;
        
        // Also update cost price.
        // In a complex system, we might calculate a weighted average cost.
        // For simplicity here, we overwrite it with the latest cost per unit.
        await txn.update(
          'products',
          {
            'current_qty': newQty,
            'cost_price': costPerUnit,
            'updated_at': DateTime.now().toIso8601String()
          },
          where: 'id = ?',
          whereArgs: [productId],
        );

        // 3. Dismiss Low-Stock Alerts
        // If the new quantity brings us above the threshold, any lingering
        // low-stock alerts for this product should be marked as read.
        if (newQty > product.lowStockThreshold) {
           await txn.update(
             'alerts',
             {'is_read': 1},
             where: 'product_id = ? AND type = ? AND is_read = 0',
             whereArgs: [productId, 'low_stock'],
           );
        }
      });
      return true;
    } catch (e) {
      // The transaction automatically rolls back if an error was thrown above.
      // We catch the error and return false so the UI can show a generic failure message.
      return false;
    }
  }
}
