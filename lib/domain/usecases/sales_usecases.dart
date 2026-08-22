import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/sale_line_item_model.dart';
import 'package:inventori/data/repositories/sales_repository.dart';
import 'package:inventori/data/repositories/product_repository.dart';

class SalesUseCases {
  final SalesRepository salesRepository;
  final ProductRepository productRepository;

  SalesUseCases({
    required this.salesRepository,
    required this.productRepository,
  });

  /// Records a new sale transaction.
  ///
  /// NOTE: Supabase Postgres Triggers automatically deduct the stock quantities
  /// and generate low-stock alerts. We just need to insert the sale!
  Future<void> recordSale({
    required int storeId,
    required String recordedBy,
    required List<Map<String, dynamic>> items,
    String? notes,
  }) async {
    int totalAmount = 0;
    int totalCost = 0;
    int totalProfit = 0;

    List<SaleLineItemModel> lineItemsToInsert = [];

    for (var item in items) {
      final int pId = item['product_id'];
      final num rawQty = item['quantity'];
      final int qtyToSell = rawQty.toInt();
      final String saleType = item['sale_type'] ?? 'item';

      final product = await productRepository.getProductById(pId);
      if (product == null) throw Exception('Product $pId not found');

      final looseItemsSold = saleType == 'package'
          ? (qtyToSell * product.itemsPerPackage)
          : qtyToSell;

      if (product.currentTotalItems < looseItemsSold) {
        throw Exception('Insufficient stock for ${product.name}');
      }

      final sellingPrice = saleType == 'package'
          ? product.sellingPricePerPackage
          : product.sellingPricePerItem;
      final costPrice = saleType == 'package'
          ? product.costPricePerPackage
          : product.costPricePerItem;

      final lineTotal = qtyToSell * sellingPrice;
      final lineCost = qtyToSell * costPrice;

      totalAmount += lineTotal;
      totalCost += lineCost;
      totalProfit += (lineTotal - lineCost);

      lineItemsToInsert.add(
        SaleLineItemModel(
          saleId: 0,
          productId: product.id!,
          productName: product.name,
          saleType: saleType,
          quantitySold: qtyToSell,
          sellingPrice: sellingPrice,
          costPrice: costPrice,
          lineTotal: lineTotal,
        ),
      );
    }

    final sale = SaleModel(
      storeId: storeId,
      recordedBy: recordedBy,
      totalAmount: totalAmount,
      totalCost: totalCost,
      profit: totalProfit,
      notes: notes,
    );

    await salesRepository.createSale(sale, lineItemsToInsert);
  }
}
