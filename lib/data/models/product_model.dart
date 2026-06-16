/// {@template product_model}
/// A model class representing a product in the inventory.
///
/// Layer: **Data** — Maps directly to the `products` table in the SQLite database.
///
/// Responsibilities:
///   - Store fundamental product data (name, prices, stock levels).
///   - Convert to and from database rows via [fromMap] and [toMap].
///   - Support immutable updates via [copyWith].
///
/// What it does NOT do:
///   - It does not automatically track stock additions or subtractions (handled
///     by [StockEntryModel] and [SaleLineItemModel] inserts).
///   - Does not notify UI listeners.
///
/// Money convention:
///   [costPrice] and [sellingPrice] are stored as integers (e.g., kobo or cents)
///   to avoid floating-point math errors.
///
/// Quantity convention:
///   [currentQty] and [lowStockThreshold] are stored as [double] to support
///   partial units (e.g., 0.5 kg).
/// {@endtemplate}
class ProductModel {
  /// The unique identifier of the product.
  /// 
  /// Null if not yet saved to the database.
  final int? id;
  
  /// The human-readable name of the product.
  final String name;
  
  /// The unit of measurement for the product (e.g., "kg", "pieces", "litres").
  final String unit;
  
  /// The cost price of the product per unit.
  /// 
  /// Stored as an integer.
  final int costPrice;
  
  /// The selling price of the product per unit.
  /// 
  /// Stored as an integer.
  final int sellingPrice;
  
  /// The current quantity of the product in stock.
  /// 
  /// Maintained as a double for partial units.
  final double currentQty;
  
  /// The threshold at which a low stock alert should be triggered.
  final double lowStockThreshold;
  
  /// Flag indicating if the product is active.
  /// 
  /// Uses integer representation (1 for active, 0 for inactive) for SQLite compatibility.
  final int isActive;
  
  /// Synchronization status flag.
  /// 
  /// 0 for not synced, 1 for synced to the cloud/backend.
  final int synced;
  
  /// The ISO 8601 timestamp when the product was created.
  final String createdAt;
  
  /// The ISO 8601 timestamp when the product was last updated.
  final String updatedAt;

  /// Creates a new [ProductModel] instance.
  ///
  /// Requires all essential fields to be explicitly provided. 
  /// Defaults are provided for [currentQty] (0), [lowStockThreshold] (5),
  /// [isActive] (1), and [synced] (0).
  ProductModel({
    this.id,
    required this.name,
    required this.unit,
    required this.costPrice,
    required this.sellingPrice,
    this.currentQty = 0,
    this.lowStockThreshold = 5,
    this.isActive = 1,
    this.synced = 0,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Converts this [ProductModel] to a [Map] representation.
  ///
  /// Returns: A [Map<String, dynamic>] directly insertable into the `products`
  /// SQLite table.
  ///
  /// NOTE: [id] is excluded if null to permit SQLite's auto-increment behavior.
  Map<String, dynamic> toMap() {
    return {
      // Exclude null id so DB can auto-increment
      if (id != null) 'id': id,
      'name': name,
      'unit': unit,
      'cost_price': costPrice,
      'selling_price': sellingPrice,
      'current_qty': currentQty,
      'low_stock_threshold': lowStockThreshold,
      'is_active': isActive,
      'synced': synced,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  /// Creates a [ProductModel] from a [Map] representation.
  ///
  /// [param] map A map matching the columns of the `products` table.
  ///
  /// Returns: A populated [ProductModel].
  ///
  /// Throws: [TypeError] if required fields are missing or wrongly typed.
  ///
  /// NOTE: We explicitly cast `current_qty` and `low_stock_threshold` to `num`
  /// before calling `.toDouble()` because SQLite will return an `int` if the
  /// number lacks a fractional part.
  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'],
      name: map['name'],
      unit: map['unit'],
      costPrice: map['cost_price'],
      sellingPrice: map['selling_price'],
      // Cast to num first to safely handle both int and double from SQLite
      currentQty: (map['current_qty'] as num).toDouble(),
      lowStockThreshold: (map['low_stock_threshold'] as num).toDouble(),
      isActive: map['is_active'],
      synced: map['synced'],
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }

  /// Returns a new [ProductModel] with the specified fields replaced
  /// by the new values.
  ///
  /// Parameters reflect class fields. Omitted fields default to current values.
  ///
  /// Returns: A new [ProductModel] carrying the updated values.
  ProductModel copyWith({
    int? id,
    String? name,
    String? unit,
    int? costPrice,
    int? sellingPrice,
    double? currentQty,
    double? lowStockThreshold,
    int? isActive,
    int? synced,
    String? createdAt,
    String? updatedAt,
  }) {
    // If a new value isn't provided, fall back to the existing one
    return ProductModel(
      id: id ?? this.id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      costPrice: costPrice ?? this.costPrice,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      currentQty: currentQty ?? this.currentQty,
      lowStockThreshold: lowStockThreshold ?? this.lowStockThreshold,
      isActive: isActive ?? this.isActive,
      synced: synced ?? this.synced,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
