/// {@template pos_screen}
/// The Point of Sale (POS) screen for processing customer transactions.
/// 
/// Layer: **Presentation** — this widget combines the product catalog with
/// a shopping cart to facilitate checkout.
///
/// Responsibilities:
///   - Display a grid of available products fetched from [productRepositoryProvider].
///   - Allow users to add products to their cart, checking stock availability.
///   - Display the current order (cart) and subtotal.
///   - Process the checkout by delegating to [salesUseCasesProvider].
///
/// What it does NOT do:
///   - It does not manage cart state directly; it uses [cartProvider].
///   - It does not calculate the subtotal; [cartProvider] handles that.
///   - It does not persist the sale itself; it delegates to the domain layer.
///
/// Related files:
///   - [cartProvider]: Manages the state of the shopping cart.
///   - [salesUseCasesProvider]: Handles the business logic for recording a sale.
///   - [ProductModel]: The domain model representing products to sell.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/cart_provider.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/data/models/product_model.dart';

/// The Point of Sale (POS) screen for processing customer transactions.
/// 
/// This screen displays available products and allows the user to add them
/// to a shopping cart. It manages the current order, calculates subtotals,
/// and processes the final checkout.
class PosScreen extends ConsumerStatefulWidget {
  /// Creates a new [PosScreen] widget.
  ///
  /// The [key] parameter is optional and used to control how one widget
  /// replaces another widget in the tree.
  const PosScreen({super.key});

  /// Creates the mutable state for this widget at a given location in the tree.
  /// 
  /// Returns a [ConsumerState] that manages the state for [PosScreen].
  @override
  ConsumerState<PosScreen> createState() => _PosScreenState();
}

/// The state class for [PosScreen].
/// 
/// Manages the local list of products available for sale.
/// Uses a [ConsumerState] to access Riverpod providers like the cart and auth.
class _PosScreenState extends ConsumerState<PosScreen> {
  /// The list of products fetched from the repository to display in the grid.
  List<ProductModel> _products = [];

  /// Called when this widget is inserted into the tree.
  /// 
  /// Triggers the initial loading of products.
  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  /// Fetches active products and updates the state.
  /// 
  /// Returns: void. Side-effect: updates [_products] and calls [setState].
  void _loadProducts() async {
    // Fetch products from the data layer via the provider.
    final products = await ref.read(productRepositoryProvider).getActiveProducts();
    setState(() {
      _products = products;
    });
  }

  /// Processes the current cart contents and records the sale.
  /// 
  /// Validates that the cart is not empty and a user is logged in. Then maps
  /// the cart items to the format expected by the domain layer and calls
  /// [salesUseCasesProvider] to record the sale.
  /// 
  /// Returns: void. Side-effect: clears the cart on success, shows a toast,
  /// and reloads the products to reflect updated stock levels.
  /// 
  /// NOTE: This async method checks if the widget is [mounted] before
  ///       interacting with the context (showing toasts) to prevent errors.
  void _checkout() async {
    final cart = ref.read(cartProvider);
    // Early exit if there's nothing to checkout.
    if (cart.isEmpty) return;

    final user = ref.read(authProvider).user;
    // Early exit if the user session is somehow invalid during checkout.
    if (user == null) return;

    // Map the cart items into the dictionary structure expected by the use case.
    final itemsToRecord = cart.map((c) => {
      'product_id': c.product.id,
      'quantity': c.quantity,
    }).toList();

    // Delegate the actual transactional work to the domain layer.
    final success = await ref.read(salesUseCasesProvider).recordSale(
      recordedBy: user.id!,
      items: itemsToRecord,
    );

    // Ensure the widget is still in the tree before updating the UI.
    if (mounted) {
      if (success) {
        // Show success feedback to the user.
        ShadToaster.of(context).show(
          const ShadToast(description: Text('Sale completed successfully!')),
        );
        // Clear the cart via the provider so the next customer starts fresh.
        ref.read(cartProvider.notifier).clearCart();
        // Refresh product stock levels to account for the items just sold.
        _loadProducts(); 
      } else {
        // Provide error feedback if the transaction failed (e.g., concurrent stock depletion).
        ShadToaster.of(context).show(
          const ShadToast.destructive(description: Text('Checkout failed. Stock may have changed.')),
        );
      }
    }
  }

  /// Describes the part of the user interface represented by this widget.
  /// 
  /// Parameters:
  ///   [context] - The build context for this widget.
  /// 
  /// Returns: A [Widget] representing the entire POS screen layout, split
  ///          between a product grid and a cart sidebar.
  @override
  Widget build(BuildContext context) {
    // Watch the cart state to reactively build the sidebar and subtotal.
    final cart = ref.watch(cartProvider);
    // Read the subtotal getter from the cart notifier.
    final subtotal = ref.read(cartProvider.notifier).subtotal;

    return Scaffold(
      appBar: AppBar(title: const Text('Point of Sale')),
      body: Row(
        children: [
          // Left Side: Product Grid
          Expanded(
            flex: 2,
            child: _products.isEmpty
              ? const Center(child: Text('No products available.'))
              : GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    childAspectRatio: 1.0,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final p = _products[index];
                    return GestureDetector(
                      onTap: () {
                        // Prevent adding out-of-stock items to the cart.
                        if (p.currentQty > 0) {
                          ref.read(cartProvider.notifier).addItem(p);
                        } else {
                          // Show an error toast if the user taps an out-of-stock product.
                          ShadToaster.of(context).show(
                            ShadToast.destructive(description: Text('${p.name} is out of stock')),
                          );
                        }
                      },
                      child: ShadCard(
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                            const SizedBox(height: 8),
                            // Selling price is stored in kobo, divide by 100 for display.
                            Text('₦${p.sellingPrice / 100}'),
                            const SizedBox(height: 4),
                            // Render stock quantity dynamically colored (green for in-stock, red for out-of-stock).
                            Text('${p.currentQty} ${p.unit} left', style: TextStyle(color: p.currentQty > 0 ? Colors.green : Colors.red, fontSize: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
          
          // Right Side: Cart Sidebar
          Container(
            width: 350,
            decoration: BoxDecoration(
              border: Border(left: BorderSide(color: Colors.grey.shade300)),
              color: Colors.white,
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  color: Colors.deepPurple.shade50,
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart),
                      SizedBox(width: 8),
                      Text('Current Order', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),
                
                Expanded(
                  child: cart.isEmpty
                    ? const Center(child: Text('Cart is empty'))
                    : ListView.builder(
                        itemCount: cart.length,
                        itemBuilder: (context, index) {
                          final item = cart[index];
                          return ListTile(
                            title: Text(item.product.name),
                            // Selling price is stored in kobo, divide by 100 for display.
                            subtitle: Text('₦${item.product.sellingPrice / 100} x ${item.quantity}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline),
                                  onPressed: () {
                                    // Decrement quantity. If it hits 0, the provider removes the item.
                                    ref.read(cartProvider.notifier).updateQuantity(item.product.id!, item.quantity - 1);
                                  },
                                ),
                                Text('${item.quantity}'),
                                IconButton(
                                  icon: const Icon(Icons.add_circle_outline),
                                  onPressed: () {
                                    // Increment quantity by re-adding the product to the cart.
                                    ref.read(cartProvider.notifier).addItem(item.product);
                                  },
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                ),
                
                // Checkout Section
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, -5))
                    ]
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal', style: TextStyle(fontSize: 18)),
                          // Subtotal is in kobo, divide by 100.
                          Text('₦${subtotal / 100}', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      ShadButton(
                        // Disable the checkout button entirely if the cart is empty.
                        onPressed: cart.isEmpty ? null : _checkout,
                        child: const Text('CHECKOUT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}
