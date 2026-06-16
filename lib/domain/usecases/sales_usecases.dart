import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/sale_line_item_model.dart';
import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/data/models/alert_model.dart';

class SalesUseCases {
  /// The database helper used to execute SQLite queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Records a new sale transaction and updates inventory quantities.
  ///
  /// This workflow performs several actions atomically within a single SQLite transaction:
  /// 1. Validates that sufficient stock exists for all items and calculates totals.
  /// 2. Inserts a new [SaleModel] into the database.
  /// 3. Inserts individual [SaleLineItemModel] records for each item sold.
  /// 4. Updates the remaining quantity for each sold product.
  /// 5. Triggers a 'low_stock' alert if a product's stock falls below its threshold.
  ///
  /// [param] recordedBy The ID of the user recording the sale.
  /// [param] items A list of maps, where each map must contain `product_id` (int)
  ///               and `quantity` (double).
  ///
  /// Returns: `true` if the transaction is successful and committed; otherwise,
  ///          returns `false` if stock is insufficient or a DB error occurs.
  ///
  /// NOTE: This entire method runs inside `db.transaction()`. If any item throws
  ///       an exception (e.g., insufficient stock), the whole sale is aborted,
  ///       ensuring no partial sales are recorded.
  Future<bool> recordSale({
    required int recordedBy,
    required List<Map<String, dynamic>> items,
  }) async {
    final db = await _dbHelper.database;
    
    try {
      await db.transaction((txn) async {
        int totalAmount = 0;
        int totalCost = 0;
        int totalProfit = 0;
        
        List<SaleLineItemModel> lineItemsToInsert = [];
        List<ProductModel> updatedProducts = [];
        
        // 1. Validate Stock & Calculate Totals
        // Iterate over the cart items to ensure we can fulfill the order.
        for (var item in items) {
          final int pId = item['product_id'];
          final double qtyToSell = item['quantity'];
          
          final List<Map<String, dynamic>> pMaps = await txn.query(
            'products',
            where: 'id = ?',
            whereArgs: [pId],
          );
          
          if (pMaps.isEmpty) {
            throw Exception('Product $pId not found');
          }
          
          final product = ProductModel.fromMap(pMaps.first);
          
          // Domain rule: Cannot sell more than we have in stock.
          if (product.currentQty < qtyToSell) {
             throw Exception('Insufficient stock for ${product.name}');
          }
          
          // Calculate line totals directly.
          final lineTotal = (qtyToSell * product.sellingPrice).toInt();
          final lineCost = (qtyToSell * product.costPrice).toInt();
          
          totalAmount += lineTotal;
          totalCost += lineCost;
          totalProfit += (lineTotal - lineCost);
          
          // Pre-build the line item models. We use 0 as a placeholder for saleId
          // because the sale record hasn't been inserted yet to generate an ID.
          lineItemsToInsert.add(SaleLineItemModel(
            saleId: 0,
            productId: product.id!,
            productName: product.name,
            quantitySold: qtyToSell,
            sellingPrice: product.sellingPrice,
            costPrice: product.costPrice,
            lineTotal: lineTotal,
          ));
          
          // Pre-calculate the updated product state.
          updatedProducts.add(product.copyWith(
            currentQty: product.currentQty - qtyToSell,
            updatedAt: DateTime.now().toIso8601String(),
          ));
        }
        
        // 2. Insert Sale
        // Now that validation passed, record the parent sale record.
        final sale = SaleModel(
          recordedBy: recordedBy,
          totalAmount: totalAmount,
          totalCost: totalCost,
          profit: totalProfit,
          recordedAt: DateTime.now().toIso8601String(),
        );
        final saleId = await txn.insert('sales', sale.toMap());
        
        // 3. Insert Line Items & Update Quantities & Check Low Stock
        for (int i = 0; i < lineItemsToInsert.length; i++) {
           // Attach the newly generated saleId to each line item before insert.
           final lineItem = lineItemsToInsert[i].copyWith(saleId: saleId);
           await txn.insert('sale_line_items', lineItem.toMap());
           
           final updatedProduct = updatedProducts[i];
           // Deduct the inventory quantity.
           await txn.update(
             'products',
             {'current_qty': updatedProduct.currentQty, 'updated_at': updatedProduct.updatedAt},
             where: 'id = ?',
             whereArgs: [updatedProduct.id],
           );
           
           // Domain rule: Trigger low stock alert if the sale pushes inventory
           // below the warning threshold.
           if (updatedProduct.currentQty <= updatedProduct.lowStockThreshold) {
              // Check if an unread alert already exists to prevent spamming duplicates.
              final existingAlerts = await txn.query(
                'alerts',
                where: 'product_id = ? AND type = ? AND is_read = 0',
                whereArgs: [updatedProduct.id, 'low_stock']
              );
              
              if (existingAlerts.isEmpty) {
                 final alert = AlertModel(
                   type: 'low_stock',
                   productId: updatedProduct.id,
                   message: '${updatedProduct.name} is running low on stock (${updatedProduct.currentQty} ${updatedProduct.unit} left).',
                   createdAt: DateTime.now().toIso8601String(),
                 );
                 await txn.insert('alerts', alert.toMap());
              }
           }
        }
      });
      // Return true only if db.transaction completes without throwing.
      return true;
    } catch (e) {
      // Transaction rolled back automatically on throw.
      return false;
    }
  }
}
