import 'package:inventori/data/datasources/database_helper.dart';
import 'package:inventori/data/models/product_model.dart';

/// A repository class that handles data operations related to products.
///
/// Pattern: **Repository**
///
/// What it manages:
///   - CRUD operations exclusively for the `products` table.
///
/// What it does NOT do:
///   - Manage complex stock inventory movements (handled by `StockEntryRepository` and UseCases).
///   - Hold UI or app state.
///
/// Gotchas:
///   - Deletions are "soft" (setting `is_active` to 0) so that historical sales reports
///     do not break foreign key references.
class ProductRepository {
  /// The local database instance used for executing queries.
  final DatabaseHelper _dbHelper = DatabaseHelper();

  /// Creates a new product in the database.
  ///
  /// [param] product The product data model to persist.
  ///
  /// Returns:
  ///   A [Future] completing with the newly inserted row ID.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// Example:
  /// ```dart
  /// final id = await repo.createProduct(myProduct);
  /// ```
  Future<int> createProduct(ProductModel product) async {
    final db = await _dbHelper.database;
    return await db.insert('products', product.toMap());
  }

  /// Retrieves a product by its unique ID.
  ///
  /// [param] id The integer ID of the product to fetch.
  ///
  /// Returns:
  ///   A [Future] completing with a [ProductModel] if found, or `null` if no product exists with the given ID.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<ProductModel?> getProductById(int id) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );

    // Check if the result set is non-empty before attempting to parse.
    if (maps.isNotEmpty) {
      return ProductModel.fromMap(maps.first);
    }
    return null;
  }

  /// Retrieves a list of all active products.
  ///
  /// Typically used for populating the catalog or POS screen.
  ///
  /// [param] none
  ///
  /// Returns:
  ///   A [Future] completing with a [List] of [ProductModel]s whose `is_active`
  ///   status is 1, ordered alphabetically by name. Returns an empty list if none exist.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<List<ProductModel>> getActiveProducts() async {
    final db = await _dbHelper.database;
    // Query only active products and sort alphabetically for a better user experience.
    final List<Map<String, dynamic>> maps = await db.query(
      'products',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );

    return List.generate(maps.length, (i) {
      return ProductModel.fromMap(maps[i]);
    });
  }

  /// Updates an existing product in the database.
  ///
  /// [param] product The product model containing the updated details. Must have a valid `id`.
  ///
  /// Returns:
  ///   A [Future] completing with the number of rows affected.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  Future<int> updateProduct(ProductModel product) async {
    final db = await _dbHelper.database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  /// Soft deletes a product by setting its `is_active` status to 0.
  ///
  /// Hides the product from active listings without permanently destroying its data,
  /// preserving historical reports and foreign key relations in the `sales` tables.
  ///
  /// [param] id The integer ID of the product to soft delete.
  ///
  /// Returns:
  ///   A [Future] completing with the number of rows affected.
  ///
  /// Throws:
  ///   Platform exceptions on database failure.
  ///
  /// NOTE: This also updates the `updated_at` timestamp.
  Future<int> softDeleteProduct(int id) async {
    final db = await _dbHelper.database;
    // We only update the necessary flags, avoiding pulling the whole product object.
    return await db.update(
      'products',
      {'is_active': 0, 'updated_at': DateTime.now().toIso8601String()},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
  
  // Note: updating quantity safely typically happens in a transaction
  // inside an Automation Engine Workflow (usecase), not here.
}
