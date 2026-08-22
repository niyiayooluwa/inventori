import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:inventori/data/models/stock_entry_model.dart';

class StockEntryRepository {
  final _supabase = Supabase.instance.client;

  Future<int> createStockEntry(StockEntryModel entry) async {
    final response = await _supabase
        .from('stock_entries')
        .insert(entry.toMap()..remove('id'))
        .select('id')
        .single();
    return response['id'] as int;
  }

  Future<List<StockEntryModel>> getStockEntriesForProduct(
    int storeId,
    int productId,
  ) async {
    final response = await _supabase
        .from('stock_entries')
        .select()
        .eq('store_id', storeId)
        .eq('product_id', productId)
        .order('recorded_at', ascending: false);

    return (response as List)
        .map((data) => StockEntryModel.fromMap(data))
        .toList();
  }

  /// Streams stock entries (excluding invisible system compensating entries)
  Stream<List<StockEntryModel>> streamStockEntries(int storeId) {
    return _supabase
        .from('stock_entries')
        .stream(primaryKey: ['id'])
        .eq('store_id', storeId)
        .order('recorded_at', ascending: false)
        .map(
          (maps) => maps
              .where((m) => m['notes'] != 'SYSTEM_COMPENSATING_ENTRY')
              .map((m) => StockEntryModel.fromMap(m))
              .toList(),
        );
  }

  /// Voids a stock entry by marking it voided and inserting a compensating entry.
  Future<void> voidStockEntry(StockEntryModel entry, String voidedBy) async {
    // 1. Mark original as voided
    await _supabase
        .from('stock_entries')
        .update({'is_voided': 1})
        .eq('id', entry.id!);

    // 2. Insert compensating entry with negative quantity (trigger subtracts stock)
    await _supabase.from('stock_entries').insert({
      'store_id': entry.storeId,
      'product_id': entry.productId,
      'entry_type': entry.entryType, // same type — trigger reverses correctly
      'quantity_added': -(entry.quantityAdded), // negative → trigger subtracts
      'cost_per_unit': 0,
      'recorded_by': voidedBy,
      'notes': 'SYSTEM_COMPENSATING_ENTRY',
    });
  }
}
