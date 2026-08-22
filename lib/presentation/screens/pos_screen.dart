import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/presentation/widgets/cart_sheet.dart';

class CartItem {
  final ProductModel product;
  double quantity;

  CartItem({required this.product, this.quantity = 1});
}

class PosScreen extends HookConsumerWidget {
  const PosScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    // Local cart state using hooks for immediate UI reactivity
    final cart = useState<List<CartItem>>([]);
    final isCheckingOut = useState<bool>(false);
    final searchQuery = useState<String>('');

    // Fetch Products from the database using riverpod
    final productsAsync = ref.watch(productsStreamProvider);
    final allProducts = productsAsync.value ?? [];

    final products = allProducts
        .where(
          (p) => p.name.toLowerCase().contains(searchQuery.value.toLowerCase()),
        )
        .toList();

    // Computed Cart Totals
    final totalItems = cart.value.fold<double>(
      0,
      (sum, item) => sum + item.quantity,
    );
    final totalPrice = cart.value.fold<double>(
      0,
      (sum, item) => sum + (item.product.sellingPricePerItem * item.quantity),
    );

    void addToCart(ProductModel product) {
      if (product.currentTotalItems <= 0) {
        ShadToaster.of(context).show(
          ShadToast.destructive(
            description: Text('${product.name} is out of stock'),
          ),
        );
        return;
      }

      final existingIndex = cart.value.indexWhere(
        (item) => item.product.id == product.id,
      );

      if (existingIndex >= 0) {
        // Prevent adding more than available stock
        if (cart.value[existingIndex].quantity >= product.currentTotalItems) {
          ShadToaster.of(context).show(
            const ShadToast.destructive(
              description: Text('Cannot add more than available stock'),
            ),
          );
          return;
        }

        final updatedCart = List<CartItem>.from(cart.value);
        updatedCart[existingIndex].quantity++;
        cart.value = updatedCart;
      } else {
        cart.value = [...cart.value, CartItem(product: product)];
      }
      
      // Removed the annoying continuous toast here per request
    }

    void handleCheckout() async {
      if (cart.value.isEmpty) {
        ShadToaster.of(
          context,
        ).show(const ShadToast.destructive(description: Text('Cart is empty')));
        return;
      }
      
      // Confirm before charging
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Sale'),
          content: Text('Charge customer ₦${totalPrice.toStringAsFixed(0)}?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Charge'),
            ),
          ],
        ),
      );
      
      if (confirm != true) return;

      isCheckingOut.value = true;
      try {
        final user = ref.read(authStateProvider).value;
        final userId = user?.id ?? '';

        final items = cart.value
            .map(
              (item) => {
                'product_id': item.product.id,
                'quantity': item.quantity,
              },
            )
            .toList();

        final storeId = ref.read(currentStoreIdProvider) ?? 0;
        await ref
            .read(salesUseCasesProvider)
            .recordSale(storeId: storeId, recordedBy: userId, items: items);

        ref.invalidate(productsStreamProvider);

        if (context.mounted) {
          cart.value = [];
          ShadToaster.of(context).show(
            const ShadToast(
              description: Text('Checkout successful! Transaction recorded.'),
            ),
          );
          if (context.canPop()) {
            context.pop();
          }
        }
      } catch (e) {
        if (context.mounted) {
          ShadToaster.of(context).show(
            ShadToast.destructive(
              description: Text('Error during checkout: $e'),
            ),
          );
        }
      } finally {
        isCheckingOut.value = false;
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        backgroundColor: colorScheme.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        title: Text(
          'Point of Sale',
          style: textTheme.h4.copyWith(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.close, color: colorScheme.mutedForeground),
            onPressed: () {
              if (context.canPop()) {
                context.pop();
              }
            },
            tooltip: 'Cancel Sale',
            splashRadius: 24,
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(color: colorScheme.border, height: 1),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: ShadInput(
              placeholder: const Text('Search products...'),
              onChanged: (value) => searchQuery.value = value,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(
              'TAP PRODUCTS TO ADD',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: colorScheme.mutedForeground,
                letterSpacing: 1.2,
              ),
            ),
          ),
          Expanded(
            child: productsAsync.isLoading
                ? const Center(child: CircularProgressIndicator())
                : products.isEmpty
                ? Center(
                    child: Text(
                      'No products available.',
                      style: TextStyle(color: colorScheme.mutedForeground),
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 8,
                    ),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.1,
                        ),
                    itemCount: products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      final isLowStock =
                          product.currentTotalItems <=
                          product.lowStockThresholdItems;

                      return InkWell(
                        onTap: () => addToCart(product),
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: colorScheme.background,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colorScheme.border),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 4,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  height: 1.2,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${product.currentTotalItems} in stock',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: isLowStock
                                      ? colorScheme.destructive
                                      : Colors.teal[600],
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '₦${product.sellingPricePerItem}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),

          // Bottom Checkout Bar
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(20).copyWith(bottom: 20),
              decoration: BoxDecoration(
                color: colorScheme.background,
                border: Border(top: BorderSide(color: colorScheme.border)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Current Order (${totalItems.toStringAsFixed(totalItems.truncateToDouble() == totalItems ? 0 : 1)})',
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: colorScheme.mutedForeground,
                            ),
                          ),
                          Text(
                            '₦${totalPrice.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      TextButton.icon(
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: colorScheme.background,
                            shape: const RoundedRectangleBorder(
                              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                            ),
                            builder: (context) => CartSheet(cart: cart),
                          );
                        },
                        icon: const Icon(Icons.shopping_cart_outlined),
                        label: const Text('View Cart'),
                        style: TextButton.styleFrom(
                          foregroundColor: colorScheme.foreground,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton(
                      onPressed: isCheckingOut.value || cart.value.isEmpty
                          ? null
                          : handleCheckout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[600],
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: colorScheme.muted,
                        disabledForegroundColor: colorScheme.mutedForeground,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isCheckingOut.value
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Charge Customer',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
