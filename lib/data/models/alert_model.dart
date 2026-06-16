/// {@template alert_model}
/// A model class representing a system alert.
///
/// Layer: **Data** — Maps to the `alerts` table in the SQLite database.
///
/// Responsibilities:
///   - Hold data for alerts shown to the user (e.g., low stock warnings).
///   - Provide mapping logic for database storage and retrieval.
///
/// What it does NOT do:
///   - Does not evaluate whether an alert *should* be generated. That logic
///     lives in the domain/inventory usecases.
/// {@endtemplate}
class AlertModel {
  /// The unique identifier of the alert.
  /// 
  /// Null if not yet saved to the database.
  final int? id;
  
  /// The type of the alert (e.g., 'low_stock', 'expiry', 'system').
  final String type;
  
  /// The ID of the product related to this alert, if applicable.
  /// 
  /// Nullable because some alerts might be system-wide rather than product-specific.
  final int? productId;
  
  /// The main text content/message of the alert to be displayed to the user.
  final String message;
  
  /// Flag indicating if the alert has been read.
  /// 
  /// Uses integer representation (1 for read, 0 for unread) for SQLite.
  final int isRead;
  
  /// Synchronization status flag.
  /// 
  /// 0 for not synced, 1 for synced.
  final int synced;
  
  /// The ISO 8601 timestamp when the alert was created.
  final String createdAt;

  /// Creates a new [AlertModel] instance.
  ///
  /// Requires [type], [message], and [createdAt]. Default values are provided
  /// for [isRead] (0) and [synced] (0).
  AlertModel({
    this.id,
    required this.type,
    this.productId,
    required this.message,
    this.isRead = 0,
    this.synced = 0,
    required this.createdAt,
  });

  /// Converts this [AlertModel] to a [Map] representation.
  ///
  /// Returns: A [Map<String, dynamic>] mapping properties to `alerts` table columns.
  ///
  /// NOTE: [id] is excluded if null to permit SQLite's auto-increment behavior.
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type,
      'product_id': productId,
      'message': message,
      'is_read': isRead,
      'synced': synced,
      'created_at': createdAt,
    };
  }

  /// Creates an [AlertModel] from a [Map] representation.
  ///
  /// [param] map A map matching the database schema.
  ///
  /// Returns: A populated [AlertModel].
  factory AlertModel.fromMap(Map<String, dynamic> map) {
    return AlertModel(
      id: map['id'],
      type: map['type'],
      productId: map['product_id'],
      message: map['message'],
      isRead: map['is_read'],
      synced: map['synced'],
      createdAt: map['created_at'],
    );
  }

  /// Returns a new [AlertModel] with the specified fields replaced
  /// by the new values.
  ///
  /// Parameters reflect class fields. Omitted fields default to current values.
  ///
  /// Returns: A new [AlertModel] carrying the updated values.
  AlertModel copyWith({
    int? id,
    String? type,
    int? productId,
    String? message,
    int? isRead,
    int? synced,
    String? createdAt,
  }) {
    // If a new value isn't provided, fall back to the existing one
    return AlertModel(
      id: id ?? this.id,
      type: type ?? this.type,
      productId: productId ?? this.productId,
      message: message ?? this.message,
      isRead: isRead ?? this.isRead,
      synced: synced ?? this.synced,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
