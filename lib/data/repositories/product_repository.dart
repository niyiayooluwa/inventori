import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:inventori/data/models/product_model.dart';

/// A repository class that handles data operations related to products.
///
/// Pattern: **Repository**
class ProductRepository {
  /// The Supabase client instance used for executing queries.
  final _supabase = Supabase.instance.client;

  /// Creates a new product in the database.
  Future<int> createProduct(ProductModel product) async {
    final response = await _supabase
        .from('products')
        .insert(product.toMap()..remove('id'))
        .select('id')
        .single();
    return response['id'] as int;
  }

  /// Retrieves a product by its unique ID.
  Future<ProductModel?> getProductById(int id) async {
    final response = await _supabase
        .from('products')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (response != null) {
      return ProductModel.fromMap(response);
    }
    return null;
  }

  /// Retrieves a list of all active products for a specific store.
  Future<List<ProductModel>> getActiveProducts(int storeId) async {
    final response = await _supabase
        .from('products')
        .select()
        .eq('store_id', storeId)
        .eq('is_active', 1)
        .order('name', ascending: true);

    return (response as List)
        .map((data) => ProductModel.fromMap(data))
        .toList();
  }

  /// Updates an existing product in the database.
  Future<int> updateProduct(ProductModel product) async {
    final data = product.toMap();
    data['updated_at'] = DateTime.now().toUtc().toIso8601String();

    await _supabase.from('products').update(data).eq('id', product.id!);
    return 1;
  }

  /// Soft deletes a product by setting its `is_active` status to 0.
  Future<int> softDeleteProduct(int id) async {
    await _supabase
        .from('products')
        .update({
          'is_active': 0,
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', id);
    return 1;
  }

  /// Streams active products for real-time UI updates across devices.
  Stream<List<ProductModel>> streamActiveProducts(int storeId) {
    return _supabase
        .from('products')
        .stream(primaryKey: ['id'])
        .eq('store_id', storeId)
        .order('name', ascending: true)
        .map(
          (maps) => maps
              .where((m) => (m['is_active'] as int? ?? 1) == 1)
              .map((map) => ProductModel.fromMap(map))
              .toList(),
        );
  }
}
