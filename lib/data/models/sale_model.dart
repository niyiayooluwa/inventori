/// {@template sale_model}
/// A model class representing a sales transaction.
///
/// Layer: **Data** — Maps to the `sales` table in the SQLite database.
///
/// Responsibilities:
///   - Store top-level details of a sale (totals, profit, recording user).
///   - Convert to and from database rows.
///
/// What it does NOT do:
///   - Does not store the individual items sold. Those are stored in the
///     `sale_line_items` table and mapped via [SaleLineItemModel].
///
/// Related files:
///   - [SaleLineItemModel] — the individual products attached to this sale.
/// {@endtemplate}
class SaleModel {
  /// The unique identifier of the sale.
  /// 
  /// Null if the sale has not yet been inserted into the database.
  final int? id;
  
  /// The ID of the user (e.g., attendant or owner) who recorded the sale.
  final int recordedBy;
  
  /// The total revenue amount of the sale.
  /// 
  /// Stored as an integer (e.g., in kobo/cents).
  final int totalAmount;
  
  /// The total aggregated cost of the items in the sale.
  /// 
  /// Stored as an integer.
  final int totalCost;
  
  /// The profit made from the sale.
  /// 
  /// Usually calculated as ([totalAmount] - [totalCost]).
  final int profit;
  
  /// Synchronization status flag.
  /// 
  /// 0 for not synced, 1 for synced.
  final int synced;
  
  /// The ISO 8601 timestamp when the sale was recorded.
  final String recordedAt;

  /// Creates a new [SaleModel] instance.
  ///
  /// Requires all properties to be explicitly defined, except [id] which
  /// can be null for new uninserted sales, and [synced] which defaults to 0.
  SaleModel({
    this.id,
    required this.recordedBy,
    required this.totalAmount,
    required this.totalCost,
    required this.profit,
    this.synced = 0,
    required this.recordedAt,
  });

  /// Converts this [SaleModel] to a [Map] representation.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to `sales` table columns.
  ///
  /// NOTE: [id] is excluded if it is null, allowing the database to assign it
  /// automatically on insert.
  Map<String, dynamic> toMap() {
    return {
      // Exclude ID to allow auto-incrementing during insertion.
      if (id != null) 'id': id,
      'recorded_by': recordedBy,
      'total_amount': totalAmount,
      'total_cost': totalCost,
      'profit': profit,
      'synced': synced,
      'recorded_at': recordedAt,
    };
  }

  /// Creates a [SaleModel] from a [Map] representation.
  ///
  /// [param] map A map usually fetched from the SQLite database.
  ///
  /// Returns: A populated [SaleModel].
  ///
  /// Throws: [TypeError] if a required database column is missing or wrongly typed.
  factory SaleModel.fromMap(Map<String, dynamic> map) {
    return SaleModel(
      id: map['id'],
      recordedBy: map['recorded_by'],
      totalAmount: map['total_amount'],
      totalCost: map['total_cost'],
      profit: map['profit'],
      synced: map['synced'],
      recordedAt: map['recorded_at'],
    );
  }

  /// Returns a new [SaleModel] with the specified fields replaced
  /// by the new values.
  ///
  /// Parameters reflect class fields. Omitted fields default to current values.
  ///
  /// Returns: A new [SaleModel] carrying the updated values.
  SaleModel copyWith({
    int? id,
    int? recordedBy,
    int? totalAmount,
    int? totalCost,
    int? profit,
    int? synced,
    String? recordedAt,
  }) {
    // If a new value isn't provided, fall back to the existing one
    return SaleModel(
      id: id ?? this.id,
      recordedBy: recordedBy ?? this.recordedBy,
      totalAmount: totalAmount ?? this.totalAmount,
      totalCost: totalCost ?? this.totalCost,
      profit: profit ?? this.profit,
      synced: synced ?? this.synced,
      recordedAt: recordedAt ?? this.recordedAt,
    );
  }
}
