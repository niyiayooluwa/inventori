import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/stock_entry_model.dart';
import 'package:inventori/data/repositories/product_repository.dart';
import 'package:inventori/data/repositories/sales_repository.dart';
import 'package:inventori/data/repositories/stock_entry_repository.dart';
import 'package:inventori/domain/usecases/inventory_usecases.dart';
import 'package:inventori/domain/usecases/sales_usecases.dart';
import 'package:inventori/domain/usecases/report_usecases.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

// ---------------------------------------------------------------------------
// REPOSITORIES
// ---------------------------------------------------------------------------
final productRepositoryProvider = Provider<ProductRepository>(
  (ref) => ProductRepository(),
);

final salesRepositoryProvider = Provider<SalesRepository>(
  (ref) => SalesRepository(),
);

final stockEntryRepositoryProvider = Provider<StockEntryRepository>(
  (ref) => StockEntryRepository(),
);

// ---------------------------------------------------------------------------
// USECASES
// ---------------------------------------------------------------------------
final inventoryUseCasesProvider = Provider<InventoryUseCases>((ref) {
  return InventoryUseCases(
    stockEntryRepository: ref.watch(stockEntryRepositoryProvider),
  );
});

final salesUseCasesProvider = Provider<SalesUseCases>((ref) {
  return SalesUseCases(
    salesRepository: ref.watch(salesRepositoryProvider),
    productRepository: ref.watch(productRepositoryProvider),
  );
});

final reportUseCasesProvider = Provider<ReportUseCases>((ref) => ReportUseCases());

// ---------------------------------------------------------------------------
// ACTIVE STORE  (single source of truth for store context)
//
// Watches auth. When the user logs in, fetches their store from Supabase.
// Everything else derives from this — no side-effects, no races.
// ---------------------------------------------------------------------------
final activeStoreProvider = FutureProvider<Map<String, dynamic>?>((ref) async {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return null;

  try {
    final stores = await ref.read(authRepositoryProvider).getUserStores();
    if (stores.isEmpty) return null;
    return stores.first;
  } catch (e) {
    return null;
  }
});

/// The storeId — derived from activeStoreProvider. Automatically updates
/// when auth changes. Read-only; nothing should manually write to this.
final currentStoreIdProvider = Provider<int?>((ref) {
  return ref.watch(activeStoreProvider).value?['id'] as int?;
});

/// Convenience: the store map. Null while loading or when not logged in.
final currentStoreProvider = Provider<Map<String, dynamic>?>(
  (ref) => ref.watch(activeStoreProvider).value,
);

/// True if the logged-in user owns the active store.
/// Direct UID comparison — never wrong, never racing.
final isOwnerProvider = Provider<bool>((ref) {
  final user = ref.watch(authStateProvider).value;
  final store = ref.watch(activeStoreProvider).value;
  if (user == null || store == null) return false;
  return store['owner_id'] == user.id;
});

/// Role string, kept for any code that still uses it.
final userRoleProvider = Provider<String?>(
  (ref) => ref.watch(isOwnerProvider) ? 'owner' : 'staff',
);

// ---------------------------------------------------------------------------
// REAL-TIME STREAMS  (all keyed off currentStoreIdProvider)
// ---------------------------------------------------------------------------
final productsStreamProvider = StreamProvider<List<ProductModel>>((ref) {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return Stream.value([]);
  return ref.watch(productRepositoryProvider).streamActiveProducts(storeId);
});

final salesStreamProvider = StreamProvider<List<SaleModel>>((ref) {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return Stream.value([]);
  return ref.watch(salesRepositoryProvider).streamAllSales(storeId);
});

final stockEntriesStreamProvider = StreamProvider<List<StockEntryModel>>((ref) {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return Stream.value([]);
  return ref.watch(stockEntryRepositoryProvider).streamStockEntries(storeId);
});

final alertsStreamProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final storeId = ref.watch(currentStoreIdProvider);
  if (storeId == null) return Stream.value([]);

  return Supabase.instance.client
      .from('alerts')
      .stream(primaryKey: ['id'])
      .eq('store_id', storeId)
      .order('created_at', ascending: false);
});

// ---------------------------------------------------------------------------
// MISC
// ---------------------------------------------------------------------------
final sharedPrefsProvider = FutureProvider<SharedPreferences>(
  (ref) async => SharedPreferences.getInstance(),
);

final firstLaunchProvider = FutureProvider<bool>((ref) async {
  final prefs = await ref.watch(sharedPrefsProvider.future);
  return prefs.getBool('is_first_launch') ?? true;
});
