class StockEntryModel {
  final int? id;
  final int storeId;
  final int productId;
  final String entryType;
  final int quantityAdded;
  final int costPerUnit;
  final String? expiryDate;
  final String recordedBy;
  final String? recordedAt;
  final String? notes;
  final int isVoided;

  StockEntryModel({
    this.id,
    required this.storeId,
    required this.productId,
    required this.entryType,
    required this.quantityAdded,
    required this.costPerUnit,
    this.expiryDate,
    required this.recordedBy,
    this.recordedAt,
    this.notes,
    this.isVoided = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'store_id': storeId,
      'product_id': productId,
      'entry_type': entryType,
      'quantity_added': quantityAdded,
      'cost_per_unit': costPerUnit,
      if (expiryDate != null) 'expiry_date': expiryDate,
      'recorded_by': recordedBy,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (notes != null) 'notes': notes,
      'is_voided': isVoided,
    };
  }

  factory StockEntryModel.fromMap(Map<String, dynamic> map) {
    return StockEntryModel(
      id: map['id'] as int?,
      storeId: map['store_id'] as int? ?? 0,
      productId: map['product_id'] as int? ?? 0,
      entryType: map['entry_type'] as String? ?? 'package',
      quantityAdded: map['quantity_added'] as int? ?? 0,
      costPerUnit: map['cost_per_unit'] as int? ?? 0,
      expiryDate: map['expiry_date'] as String?,
      recordedBy: map['recorded_by'] as String? ?? '',
      recordedAt: map['recorded_at'] as String?,
      notes: map['notes'] as String?,
      isVoided: map['is_voided'] as int? ?? 0,
    );
  }

  StockEntryModel copyWith({
    int? id,
    int? storeId,
    int? productId,
    String? entryType,
    int? quantityAdded,
    int? costPerUnit,
    String? expiryDate,
    String? recordedBy,
    String? recordedAt,
    String? notes,
    int? isVoided,
  }) {
    return StockEntryModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      productId: productId ?? this.productId,
      entryType: entryType ?? this.entryType,
      quantityAdded: quantityAdded ?? this.quantityAdded,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      expiryDate: expiryDate ?? this.expiryDate,
      recordedBy: recordedBy ?? this.recordedBy,
      recordedAt: recordedAt ?? this.recordedAt,
      notes: notes ?? this.notes,
      isVoided: isVoided ?? this.isVoided,
    );
  }
}
