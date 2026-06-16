/// {@template stock_entry_model}
/// A model class representing a stock entry transaction (restocking).
///
/// Layer: **Data** — Maps to the `stock_entries` table in the SQLite database.
///
/// Responsibilities:
///   - Record addition of stock for a given product.
///   - Capture cost and expiry dates at the time of entry.
///   - Provide mapping methods to and from database records.
///
/// What it does NOT do:
///   - Does not perform the actual addition of stock to the product's quantity.
///     That side-effect is handled by domain logic/database triggers.
/// {@endtemplate}
class StockEntryModel {
  /// The unique identifier of the stock entry.
  /// 
  /// Null if not yet saved to the database.
  final int? id;
  
  /// The ID of the product for which stock is added.
  /// 
  /// References the [ProductModel] being restocked.
  final int productId;
  
  /// The quantity of the product added.
  /// 
  /// Maintained as a double for partial units (e.g., 0.5 kg).
  final double quantityAdded;
  
  /// The cost per unit of the added product at the time of restocking.
  /// 
  /// Stored as an integer (e.g., in kobo/cents). Useful for weighted average cost calculation.
  final int costPerUnit;
  
  /// The expiry date of the added product, if applicable.
  /// 
  /// Nullable because non-perishable goods do not have an expiry date.
  final String? expiryDate;
  
  /// The ID of the user who recorded this stock entry.
  final int recordedBy;
  
  /// Synchronization status flag.
  /// 
  /// 0 for not synced, 1 for synced.
  final int synced;
  
  /// The ISO 8601 timestamp when the stock entry was recorded.
  final String recordedAt;

  /// Creates a new [StockEntryModel] instance.
  ///
  /// Requires all fields except [id] and [expiryDate] which are optional.
  /// Defaults [synced] to 0.
  StockEntryModel({
    this.id,
    required this.productId,
    required this.quantityAdded,
    required this.costPerUnit,
    this.expiryDate,
    required this.recordedBy,
    this.synced = 0,
    required this.recordedAt,
  });

  /// Converts this [StockEntryModel] to a [Map] representation.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to `stock_entries` table columns.
  ///
  /// NOTE: [id] is excluded if null to permit SQLite's auto-increment behavior.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'product_id': productId,
      'quantity_added': quantityAdded,
      'cost_per_unit': costPerUnit,
      'expiry_date': expiryDate,
      'recorded_by': recordedBy,
      'synced': synced,
      'recorded_at': recordedAt,
    };
  }

  /// Creates a [StockEntryModel] from a [Map] representation.
  ///
  /// [param] map A map matching the database schema.
  ///
  /// Returns: A populated [StockEntryModel].
  ///
  /// Throws: [TypeError] if required fields are missing or wrongly typed.
  ///
  /// NOTE: [quantityAdded] is explicitly cast from num to double because SQLite
  /// might return an int for whole numbers.
  factory StockEntryModel.fromMap(Map<String, dynamic> map) {
    return StockEntryModel(
      id: map['id'],
      productId: map['product_id'],
      // We cast to num first because SQLite might return an int if there are no decimals.
      quantityAdded: (map['quantity_added'] as num).toDouble(),
      costPerUnit: map['cost_per_unit'],
      expiryDate: map['expiry_date'],
      recordedBy: map['recorded_by'],
      synced: map['synced'],
      recordedAt: map['recorded_at'],
    );
  }

  /// Returns a new [StockEntryModel] with the specified fields replaced
  /// by the new values.
  ///
  /// Parameters reflect class fields. Omitted fields default to current values.
  ///
  /// Returns: A new [StockEntryModel] carrying the updated values.
  StockEntryModel copyWith({
    int? id,
    int? productId,
    double? quantityAdded,
    int? costPerUnit,
    String? expiryDate,
    int? recordedBy,
    int? synced,
    String? recordedAt,
  }) {
    // If a new value isn't provided, fall back to the existing one
    return StockEntryModel(
      id: id ?? this.id,
      productId: productId ?? this.productId,
      quantityAdded: quantityAdded ?? this.quantityAdded,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      expiryDate: expiryDate ?? this.expiryDate,
      recordedBy: recordedBy ?? this.recordedBy,
      synced: synced ?? this.synced,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
