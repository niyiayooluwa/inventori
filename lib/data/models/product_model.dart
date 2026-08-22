/// {@template product_model}
/// A model class representing a product in the inventory.
///
/// Layer: **Data** — Maps directly to the `products` table in Supabase.
///
/// Responsibilities:
///   - Store fundamental product data including packaging details.
///   - Convert to and from database rows via [fromMap] and [toMap].
///   - Support immutable updates via [copyWith].
///
/// What it does NOT do:
///   - It does not automatically track stock additions or subtractions.
///     That is handled natively by Supabase Postgres Triggers on the backend.
/// {@endtemplate}
class ProductModel {
  /// The unique identifier of the product. Null if not yet saved.
  final int? id;

  /// The ID of the store this product belongs to (Multi-tenant architecture).
  final int storeId;

  /// The human-readable name of the product.
  final String name;

  /// The packaging type (e.g., 'carton', 'bag', 'packet', 'pieces').
  final String packageType;

  /// Number of individual items inside one package.
  /// Set to 1 if the product only comes in pieces.
  final int itemsPerPackage;

  /// The cost price of a full package in kobo/cents.
  final int costPricePerPackage;

  /// The selling price of a full package in kobo/cents.
  final int sellingPricePerPackage;

  /// The cost price of a single loose item in kobo/cents.
  final int costPricePerItem;

  /// The selling price of a single loose item in kobo/cents.
  final int sellingPricePerItem;

  /// The total current stock measured in the lowest denominator (loose items).
  final int currentTotalItems;

  /// The threshold of loose items at which a low stock alert should trigger.
  final int lowStockThresholdItems;

  /// Flag indicating if the product is active (1 for active, 0 for inactive).
  final int isActive;

  /// The ISO 8601 timestamp when the product was created.
  final String? createdAt;

  /// The ISO 8601 timestamp when the product was last updated.
  final String? updatedAt;

  ProductModel({
    this.id,
    required this.storeId,
    required this.name,
    required this.packageType,
    this.itemsPerPackage = 1,
    required this.costPricePerPackage,
    required this.sellingPricePerPackage,
    required this.costPricePerItem,
    required this.sellingPricePerItem,
    this.currentTotalItems = 0,
    this.lowStockThresholdItems = 5,
    this.isActive = 1,
    this.createdAt,
    this.updatedAt,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'store_id': storeId,
      'name': name,
      'package_type': packageType,
      'items_per_package': itemsPerPackage,
      'cost_price_per_package': costPricePerPackage,
      'selling_price_per_package': sellingPricePerPackage,
      'cost_price_per_item': costPricePerItem,
      'selling_price_per_item': sellingPricePerItem,
      'current_total_items': currentTotalItems,
      'low_stock_threshold_items': lowStockThresholdItems,
      'is_active': isActive,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    };
  }

  factory ProductModel.fromMap(Map<String, dynamic> map) {
    return ProductModel(
      id: map['id'],
      storeId: map['store_id'],
      name: map['name'],
      packageType: map['package_type'],
      itemsPerPackage: map['items_per_package'] ?? 1,
      costPricePerPackage: map['cost_price_per_package'],
      sellingPricePerPackage: map['selling_price_per_package'],
      costPricePerItem: map['cost_price_per_item'],
      sellingPricePerItem: map['selling_price_per_item'],
      currentTotalItems: map['current_total_items'] ?? 0,
      lowStockThresholdItems: map['low_stock_threshold_items'] ?? 5,
      isActive: map['is_active'] ?? 1,
      createdAt: map['created_at'],
      updatedAt: map['updated_at'],
    );
  }

  ProductModel copyWith({
    int? id,
    int? storeId,
    String? name,
    String? packageType,
    int? itemsPerPackage,
    int? costPricePerPackage,
    int? sellingPricePerPackage,
    int? costPricePerItem,
    int? sellingPricePerItem,
    int? currentTotalItems,
    int? lowStockThresholdItems,
    int? isActive,
    String? createdAt,
    String? updatedAt,
  }) {
    return ProductModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      name: name ?? this.name,
      packageType: packageType ?? this.packageType,
      itemsPerPackage: itemsPerPackage ?? this.itemsPerPackage,
      costPricePerPackage: costPricePerPackage ?? this.costPricePerPackage,
      sellingPricePerPackage:
          sellingPricePerPackage ?? this.sellingPricePerPackage,
      costPricePerItem: costPricePerItem ?? this.costPricePerItem,
      sellingPricePerItem: sellingPricePerItem ?? this.sellingPricePerItem,
      currentTotalItems: currentTotalItems ?? this.currentTotalItems,
      lowStockThresholdItems:
          lowStockThresholdItems ?? this.lowStockThresholdItems,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
