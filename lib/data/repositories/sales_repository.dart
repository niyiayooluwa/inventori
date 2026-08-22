import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/sale_line_item_model.dart';

class SalesRepository {
  final _supabase = Supabase.instance.client;

  /// Creates a sale and its associated line items in the cloud database.
  Future<int> createSale(
    SaleModel sale,
    List<SaleLineItemModel> lineItems,
  ) async {
    // 1. Insert the Sale and get the new ID
    final saleResponse = await _supabase
        .from('sales')
        .insert(sale.toMap()..remove('id'))
        .select('id')
        .single();

    final newSaleId = saleResponse['id'] as int;

    // 2. Insert the Line Items linked to the new sale_id
    final itemsToInsert = lineItems.map((item) {
      final map = item.toMap();
      map['sale_id'] = newSaleId;
      map.remove('id');
      return map;
    }).toList();

    await _supabase.from('sale_line_items').insert(itemsToInsert);

    // Note: The Supabase Postgres triggers will automatically decrement the stock!
    return newSaleId;
  }

  /// Streams only non-voided sales for the live dashboard
  Stream<List<SaleModel>> streamSales(int storeId) {
    return _supabase
        .from('sales')
        .stream(primaryKey: ['id'])
        .eq('store_id', storeId)
        .order('recorded_at', ascending: false)
        .map(
          (maps) => maps
              .where((m) => (m['is_voided'] as int? ?? 0) == 0)
              .map((map) => SaleModel.fromMap(map))
              .toList(),
        );
  }

  /// Streams ALL sales including voided (for History audit view)
  Stream<List<SaleModel>> streamAllSales(int storeId) {
    return _supabase
        .from('sales')
        .stream(primaryKey: ['id'])
        .eq('store_id', storeId)
        .order('recorded_at', ascending: false)
        .map((maps) => maps.map((map) => SaleModel.fromMap(map)).toList());
  }

  /// Fetches line items for a specific sale
  Future<List<SaleLineItemModel>> getSaleLineItems(int saleId) async {
    final response = await _supabase
        .from('sale_line_items')
        .select()
        .eq('sale_id', saleId);

    return (response as List)
        .map((data) => SaleLineItemModel.fromMap(data))
        .toList();
  }

  /// Voids a sale and inserts compensating stock entries to restore inventory.
  /// The on_stock_entry trigger will automatically increment stock back.
  Future<void> voidSale(int saleId, int storeId, String voidedBy) async {
    // 1. Get line items to know what to restore
    final lineItems = await getSaleLineItems(saleId);

    // 2. Mark sale as voided
    await _supabase.from('sales').update({'is_voided': 1}).eq('id', saleId);

    // 3. Insert compensating stock entries (trigger restores stock)
    final compensatingEntries = lineItems
        .map(
          (item) => {
            'store_id': storeId,
            'product_id': item.productId,
            'entry_type': 'item', // always restore as items
            'quantity_added': item.quantitySold,
            'cost_per_unit': 0, // no cost for a void restoration
            'recorded_by': voidedBy,
            'notes': 'SYSTEM_COMPENSATING_ENTRY',
          },
        )
        .toList();

    if (compensatingEntries.isNotEmpty) {
      await _supabase.from('stock_entries').insert(compensatingEntries);
    }
  }
}
