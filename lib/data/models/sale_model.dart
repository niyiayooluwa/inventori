class SaleModel {
  final int? id;
  final int storeId;
  final String recordedBy; // UUID from Supabase Auth
  final int totalAmount;
  final int totalCost;
  final int profit;
  final String? recordedAt;
  final String? notes;
  final int isVoided; // 0 = active, 1 = voided

  SaleModel({
    this.id,
    required this.storeId,
    required this.recordedBy,
    required this.totalAmount,
    required this.totalCost,
    required this.profit,
    this.recordedAt,
    this.notes,
    this.isVoided = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'store_id': storeId,
      'recorded_by': recordedBy,
      'total_amount': totalAmount,
      'total_cost': totalCost,
      'profit': profit,
      if (recordedAt != null) 'recorded_at': recordedAt,
      if (notes != null) 'notes': notes,
      'is_voided': isVoided,
    };
  }

  factory SaleModel.fromMap(Map<String, dynamic> map) {
    return SaleModel(
      id: map['id'] as int?,
      storeId: map['store_id'] as int? ?? 0,
      recordedBy: map['recorded_by'] as String? ?? '',
      totalAmount: map['total_amount'] as int? ?? 0,
      totalCost: map['total_cost'] as int? ?? 0,
      profit: map['profit'] as int? ?? 0,
      recordedAt: map['recorded_at'] as String?,
      notes: map['notes'] as String?,
      isVoided: map['is_voided'] as int? ?? 0,
    );
  }

  SaleModel copyWith({
    int? id,
    int? storeId,
    String? recordedBy,
    int? totalAmount,
    int? totalCost,
    int? profit,
    String? recordedAt,
    String? notes,
    int? isVoided,
  }) {
    return SaleModel(
      id: id ?? this.id,
      storeId: storeId ?? this.storeId,
      recordedBy: recordedBy ?? this.recordedBy,
      totalAmount: totalAmount ?? this.totalAmount,
      totalCost: totalCost ?? this.totalCost,
      profit: profit ?? this.profit,
      recordedAt: recordedAt ?? this.recordedAt,
      notes: notes ?? this.notes,
      isVoided: isVoided ?? this.isVoided,
    );
  }
}
