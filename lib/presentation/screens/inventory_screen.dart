/// {@template inventory_screen}
/// A screen widget that manages the product inventory.
/// 
/// Layer: **Presentation** — this widget is responsible for displaying the
/// list of products and interacting with user input to add products or stock.
/// It delegates data fetching to the [productRepositoryProvider].
///
/// Responsibilities:
///   - Display a list of all active products with their current stock levels.
///   - Allow the user to add new products via [AddProductDialog].
///   - Allow the user to add stock to existing products via [AddStockDialog].
///
/// What it does NOT do:
///   - It does not directly interact with the database; it uses the repository.
///   - It does not perform stock validation logic directly.
///
/// Related files:
///   - [ProductModel]: The domain model representing a product.
///   - [AddProductDialog]: The dialog shown to create a new product.
///   - [AddStockDialog]: The dialog shown to increase product stock.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/presentation/widgets/dialogs/add_product_modal.dart';
import 'package:inventori/presentation/widgets/dialogs/add_stock_modal.dart';

/// A screen widget that manages the product inventory.
/// 
/// This screen displays a list of all active products, their current stock
/// levels, and pricing information. It provides functionality to add new
/// products and update existing stock quantities.
class InventoryScreen extends ConsumerStatefulWidget {
  /// Creates a new [InventoryScreen] widget.
  ///
  /// The [key] parameter is optional and used to control how one widget
  /// replaces another widget in the tree.
  const InventoryScreen({super.key});

  /// Creates the mutable state for this widget at a given location in the tree.
  /// 
  /// Returns a [ConsumerState] that manages the state for [InventoryScreen].
  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

/// The state class for [InventoryScreen].
/// 
/// Manages the list of active products.
/// Uses a [ConsumerState] to access Riverpod providers.
class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  /// The list of active products currently loaded.
  List<ProductModel> _products = [];

  /// Called when this widget is inserted into the tree.
  /// 
  /// Triggers the initial loading of products.
  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  /// Fetches the active products from the repository and updates the state.
  /// 
  /// Returns: void. Side-effect: updates [_products] and calls [setState].
  /// 
  /// NOTE: This is an async method that updates state without checking [mounted]
  ///       because the repository call is typically fast, but checking [mounted] is best practice.
  void _loadProducts() async {
    // Delegate data fetching to the repository provider.
    final products = await ref
        .read(productRepositoryProvider)
        .getActiveProducts();
    setState(() {
      _products = products;
    });
  }

  /// Displays a dialog to add a new product to the inventory.
  /// 
  /// Awaits the dialog's return value. If true (indicating a product was added),
  /// reloads the products list.
  /// 
  /// Returns: void. Side-effect: opens an [AddProductDialog] and may reload products.
  void _showAddProductDialog() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => const AddProductDialog(),
    );
    if (result == true) {
      // Reload products to reflect the newly added item.
      _loadProducts();
    }
  }

  /// Displays a dialog to add stock to a specific product.
  /// 
  /// Parameters:
  ///   [product] - The [ProductModel] to add stock to.
  /// 
  /// Awaits the dialog's return value. If true (indicating stock was added),
  /// reloads the products list to update quantities.
  /// 
  /// Returns: void. Side-effect: opens an [AddStockDialog] and may reload products.
  void _showAddStockDialog(ProductModel product) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AddStockDialog(product: product),
    );
    if (result == true) {
      // Reload products to reflect the updated stock levels.
      _loadProducts();
    }
  }

  /// Describes the part of the user interface represented by this widget.
  /// 
  /// Parameters:
  ///   [context] - The build context for this widget.
  /// 
  /// Returns: A [Widget] representing the entire inventory screen layout.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Inventory'),
      ),
      // Display a placeholder message if the list is empty.
      body: _products.isEmpty
          ? const Center(child: Text('No products found. Add some!'))
          : ListView.builder(
              itemCount: _products.length,
              itemBuilder: (context, index) {
                final product = _products[index];
                return ListTile(
                  title: Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  // Convert costPrice from kobo to Naira by dividing by 100.
                  subtitle: Text('Stock: ${product.currentQty} ${product.unit} | Cost: ₦${product.costPrice / 100}'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Convert sellingPrice from kobo to Naira by dividing by 100.
                      Text('₦${product.sellingPrice / 100}', style: const TextStyle(fontSize: 16)),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(Icons.add_box, color: Colors.deepPurple),
                        onPressed: () => _showAddStockDialog(product),
                        tooltip: 'Add Stock',
                      ),
                    ],
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddProductDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}
