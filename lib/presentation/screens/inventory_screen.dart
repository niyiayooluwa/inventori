import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/presentation/widgets/app_dialogs.dart';

class InventoryScreen extends HookConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    // Fetch Products from the database using riverpod
    final productsAsync = ref.watch(productsFutureProvider);
    final products = productsAsync.value ?? [];

    final user = ref.watch(authProvider).user;
    final isOwner = user?.role.toLowerCase() == 'owner';

    return Scaffold(
      backgroundColor: Colors.transparent, // Background managed by Dashboard
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Inventory',
                    style: textTheme.h4.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  
                  // "+ New Product" Button matching HTML mockup
                  if (isOwner)
                    InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const AddProductDialog(),
                      );
                    },
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.add, size: 14, color: Colors.blue[700]),
                          const SizedBox(width: 4),
                          Text(
                            'New Product',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (productsAsync.isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (products.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Text('No products in inventory.', style: TextStyle(color: colorScheme.mutedForeground)),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final product = products[index];
                  final isLowStock = product.currentQty <= product.lowStockThreshold;

                  return InkWell(
                    onTap: () {
                      // Quick-action: Tap a product to restock it
                      showDialog(
                        context: context,
                        builder: (context) => const AddStockDialog(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(
                            color: colorScheme.border,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Left side: Name and Price
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                product.name,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '₦${product.sellingPrice} / ${product.unit}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: colorScheme.mutedForeground,
                                ),
                              ),
                            ],
                          ),
                          
                          // Right side: Stock Level and Delete Button
                          Row(
                            children: [
                              Text(
                                product.currentQty.toStringAsFixed(product.currentQty.truncateToDouble() == product.currentQty ? 0 : 1),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: isLowStock ? colorScheme.destructive : colorScheme.foreground,
                                ),
                              ),
                              if (isOwner) ...[
                                const SizedBox(width: 16),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline, size: 20),
                                  color: colorScheme.destructive,
                                  onPressed: () async {
                                    await ref.read(productRepositoryProvider).softDeleteProduct(product.id!);
                                    ref.invalidate(productsFutureProvider);
                                    if (context.mounted) {
                                      ShadToaster.of(context).show(const ShadToast(description: Text('Product removed.')));
                                    }
                                  },
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: products.length,
              ),
            ),
          
          // Bottom padding for scroll clearance above the FAB/nav bar
          const SliverToBoxAdapter(
            child: SizedBox(height: 80),
          ),
        ],
      ),
    );
  }
}
