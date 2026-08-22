class SaleLineItemModel {
  final int? id;
  final int saleId;
  final int productId;
  final String productName;
  final String saleType; // 'package' or 'item'
  final int quantitySold;
  final int sellingPrice;
  final int costPrice;
  final int lineTotal;

  SaleLineItemModel({
    this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.saleType,
    required this.quantitySold,
    required this.sellingPrice,
    required this.costPrice,
    required this.lineTotal,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'product_name': productName,
      'sale_type': saleType,
      'quantity_sold': quantitySold,
      'selling_price': sellingPrice,
      'cost_price': costPrice,
      'line_total': lineTotal,
    };
  }

  factory SaleLineItemModel.fromMap(Map<String, dynamic> map) {
    return SaleLineItemModel(
      id: map['id'],
      saleId: map['sale_id'],
      productId: map['product_id'],
      productName: map['product_name'],
      saleType: map['sale_type'],
      quantitySold: map['quantity_sold'],
      sellingPrice: map['selling_price'],
      costPrice: map['cost_price'],
      lineTotal: map['line_total'],
    );
  }
}
