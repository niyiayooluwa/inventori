/// {@template sale_line_item_model}
/// A model class representing a line item in a sale transaction.
///
/// Layer: **Data** — this class maps directly to the `sale_line_items` table
/// in the SQLite database. It serves as the data transfer object (DTO)
/// between the repository and the local persistence layer.
///
/// Responsibilities:
///   - Hold data for a single item within a larger sale.
///   - Convert to and from a SQLite-compatible [Map].
///   - Provide a [copyWith] method for immutable state updates.
///
/// What it does NOT do:
///   - Does not contain business logic for calculating totals (that happens
///     in the domain layer or during creation).
///   - Does not manage database connections.
///
/// Related files:
///   - [SaleModel] — the parent sale that contains multiple line items.
/// {@endtemplate}
class SaleLineItemModel {
  /// The unique identifier of the sale line item.
  /// 
  /// Null if the item hasn't been inserted into the database yet (auto-incremented).
  final int? id;
  
  /// The ID of the sale this line item belongs to.
  /// 
  /// Acts as a foreign key linking back to the parent [SaleModel].
  final int saleId;
  
  /// The ID of the product sold.
  /// 
  /// References the [ProductModel] that was sold.
  final int productId;
  
  /// The name of the product sold at the time of sale.
  /// 
  /// Denormalised to preserve historical accuracy even if the original product is renamed or deleted.
  final String productName;
  
  /// The quantity of the product sold.
  /// 
  /// Stored as a double to support partial units (e.g., 0.5 kg).
  final double quantitySold;
  
  /// The selling price of the product at the time of sale.
  /// 
  /// Stored as an integer (e.g., in kobo/cents) to avoid floating-point errors.
  final int sellingPrice;
  
  /// The cost price of the product at the time of sale.
  /// 
  /// Stored as an integer. Used for profit calculation.
  final int costPrice;
  
  /// The total amount for this line item.
  /// 
  /// Generally calculated as ([quantitySold] * [sellingPrice]), stored directly
  /// for faster querying.
  final int lineTotal;

  /// Creates a new [SaleLineItemModel] instance.
  ///
  /// Requires all properties to be explicitly defined, except for [id] which
  /// is optional for new records.
  SaleLineItemModel({
    this.id,
    required this.saleId,
    required this.productId,
    required this.productName,
    required this.quantitySold,
    required this.sellingPrice,
    required this.costPrice,
    required this.lineTotal,
  });

  /// Converts this [SaleLineItemModel] to a [Map] representation.
  ///
  /// Returns: A [Map<String, dynamic>] with keys matching the exact database
  /// column names. The [id] key is omitted if null so SQLite can auto-increment.
  ///
  /// NOTE: This is used directly by the sqflite package for insert/update operations.
  Map<String, dynamic> toMap() {
    return {
      // Conditionally add the id only if it is present.
      if (id != null) 'id': id,
      'sale_id': saleId,
      'product_id': productId,
      'product_name': productName,
      'quantity_sold': quantitySold,
      'selling_price': sellingPrice,
      'cost_price': costPrice,
      'line_total': lineTotal,
    };
  }

  /// Creates a [SaleLineItemModel] from a [Map] representation.
  ///
  /// [param] map A map usually returned by a SQLite database query.
  ///
  /// Returns: A fully populated [SaleLineItemModel].
  ///
  /// Throws: [TypeError] if a required key is missing or is of the wrong type.
  ///
  /// NOTE: [quantitySold] is cast to [num] then [toDouble()] because SQLite
  /// sometimes returns integers for whole numbers, which would crash a direct
  /// cast to double.
  factory SaleLineItemModel.fromMap(Map<String, dynamic> map) {
    return SaleLineItemModel(
      id: map['id'],
      saleId: map['sale_id'],
      productId: map['product_id'],
      productName: map['product_name'],
      // We cast to num first because SQLite might return an int if there are no decimals.
      quantitySold: (map['quantity_sold'] as num).toDouble(),
      sellingPrice: map['selling_price'],
      costPrice: map['cost_price'],
      lineTotal: map['line_total'],
    );
  }

  /// Returns a new [SaleLineItemModel] with the specified fields replaced
  /// by the new values.
  ///
  /// Parameters match the class fields. If a parameter is not provided,
  /// the current instance's value is retained.
  ///
  /// Returns: A new [SaleLineItemModel] with updated values.
  SaleLineItemModel copyWith({
    int? id,
    int? saleId,
    int? productId,
    String? productName,
    double? quantitySold,
    int? sellingPrice,
    int? costPrice,
    int? lineTotal,
  }) {
    // Retain the old value (this.*) if a new value is not explicitly passed.
    return SaleLineItemModel(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      quantitySold: quantitySold ?? this.quantitySold,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      costPrice: costPrice ?? this.costPrice,
      lineTotal: lineTotal ?? this.lineTotal,
    );
  }
}
