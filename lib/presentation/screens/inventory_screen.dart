import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/widgets/app_dialogs.dart';

class InventoryScreen extends HookConsumerWidget {
  const InventoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    // Stream Products directly from Supabase via Riverpod
    final productsAsync = ref.watch(productsStreamProvider);
    final products = productsAsync.value ?? [];

    final isOwner = ref.watch(isOwnerProvider);

    return Scaffold(
      backgroundColor: Colors.transparent, // Background managed by Dashboard
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(productsStreamProvider);
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 16),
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
                    if (isOwner)
                      InkWell(
                        onTap: () => showDialog(
                          context: context,
                          builder: (context) => const AddProductDialog(),
                        ),
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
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
                  child: Text(
                    'No products in inventory.',
                    style: TextStyle(color: colorScheme.mutedForeground),
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final product = products[index];
                  final isLowStock =
                      product.currentTotalItems <=
                      product.lowStockThresholdItems;

                  return InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const AddStockDialog(),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: colorScheme.border),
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
                                '₦${product.sellingPricePerItem} / piece',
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
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${product.currentTotalItems ~/ product.itemsPerPackage} ${product.packageType}s',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                      color: isLowStock
                                          ? colorScheme.destructive
                                          : colorScheme.foreground,
                                    ),
                                  ),
                                  Text(
                                    '${product.currentTotalItems % product.itemsPerPackage} pieces',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: isLowStock
                                          ? colorScheme.destructive.withValues(
                                              alpha: 0.8,
                                            )
                                          : colorScheme.mutedForeground,
                                    ),
                                  ),
                                ],
                              ),
                              if (isOwner) ...[
                                const SizedBox(width: 8),
                                PopupMenuButton<String>(
                                  icon: const Icon(Icons.more_vert, size: 20),
                                  onSelected: (value) async {
                                    if (value == 'edit') {
                                      showDialog(
                                        context: context,
                                        builder: (context) => EditProductDialog(product: product),
                                      );
                                    } else if (value == 'delete') {
                                      final shouldDelete = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Delete Product?'),
                                          content: Text(
                                            'Are you sure you want to remove ${product.name} from your inventory?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () => Navigator.of(context).pop(false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () => Navigator.of(context).pop(true),
                                              child: const Text('Delete', style: TextStyle(color: Colors.red)),
                                            ),
                                          ],
                                        ),
                                      );

                                      if (shouldDelete == true && context.mounted) {
                                        try {
                                          await ref
                                              .read(productRepositoryProvider)
                                              .softDeleteProduct(product.id!);
                                          if (context.mounted) {
                                            ShadToaster.of(context).show(
                                              const ShadToast(
                                                description: Text('Product deleted successfully'),
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          if (context.mounted) {
                                            ShadToaster.of(context).show(
                                              ShadToast.destructive(
                                                description: Text('Error: $e'),
                                              ),
                                            );
                                          }
                                        }
                                      }
                                    }
                                  },
                                  itemBuilder: (context) => [
                                    const PopupMenuItem(
                                      value: 'edit',
                                      child: Text('Edit Prices'),
                                    ),
                                    const PopupMenuItem(
                                      value: 'delete',
                                      child: Text('Delete', style: TextStyle(color: Colors.red)),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }, childCount: products.length),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }
}
