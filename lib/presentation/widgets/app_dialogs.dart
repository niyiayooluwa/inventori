import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/presentation/providers/app_providers.dart';

/// A helper widget to keep all dialogs visually consistent
class _BaseDialog extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget child;

  const _BaseDialog({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    return Dialog(
      backgroundColor: colorScheme.background,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: textTheme.h4.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: colorScheme.mutedForeground,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.close,
                      color: colorScheme.mutedForeground,
                      size: 20,
                    ),
                    onPressed: () => context.pop(),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 1. ADD PRODUCT DIALOG (Updated for Package System)
// ============================================================================
class AddProductDialog extends HookConsumerWidget {
  const AddProductDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nameCtrl = useTextEditingController();
    final packageTypeCtrl = useTextEditingController(text: 'carton');
    final itemsPerPackageCtrl = useTextEditingController(text: '1');

    final costPricePkgCtrl = useTextEditingController();
    final sellPricePkgCtrl = useTextEditingController();
    final costPriceItemCtrl = useTextEditingController();
    final sellPriceItemCtrl = useTextEditingController();

    final thresholdCtrl = useTextEditingController(text: '5');
    final isLoading = useState(false);

    void submit() async {
      if (nameCtrl.text.isEmpty || sellPriceItemCtrl.text.isEmpty) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text('Please fill all required fields.'),
          ),
        );
        return;
      }

      final storeId = ref.read(currentStoreIdProvider);
      if (storeId == null) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text(
              'Fatal: No store found for this account. Please recreate your account.',
            ),
          ),
        );
        return;
      }

      isLoading.value = true;
      try {
        final product = ProductModel(
          storeId: storeId,
          name: nameCtrl.text.trim(),
          packageType: packageTypeCtrl.text.trim(),
          itemsPerPackage: int.tryParse(itemsPerPackageCtrl.text) ?? 1,
          costPricePerPackage: int.tryParse(costPricePkgCtrl.text) ?? 0,
          sellingPricePerPackage: int.tryParse(sellPricePkgCtrl.text) ?? 0,
          costPricePerItem: int.tryParse(costPriceItemCtrl.text) ?? 0,
          sellingPricePerItem: int.tryParse(sellPriceItemCtrl.text) ?? 0,
          currentTotalItems: 0,
          lowStockThresholdItems: int.tryParse(thresholdCtrl.text) ?? 5,
        );

        await ref.read(productRepositoryProvider).createProduct(product);

        if (context.mounted) {
          context.pop();
          ShadToaster.of(context).show(
            const ShadToast(description: Text('New product added to catalog')),
          );
        }
      } catch (e, st) {
        debugPrint('AddProduct Error: $e\n$st');
        if (context.mounted) {
          ShadToaster.of(
            context,
          ).show(ShadToast.destructive(description: Text('Error: $e')));
        }
      } finally {
        if (context.mounted) {
          isLoading.value = false;
        }
      }
    }

    return _BaseDialog(
      title: 'Create New Product',
      subtitle: 'Define packages and single items.',
      child: Flexible(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Product Name',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 8),
              ShadInput(
                controller: nameCtrl,
                placeholder: const Text('e.g. Indomie'),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Package Type',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ShadInput(
                          controller: packageTypeCtrl,
                          placeholder: const Text('e.g. carton'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Items per Package',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ShadInput(
                          controller: itemsPerPackageCtrl,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text(
                'PACKAGE PRICING (Bulk)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ShadInput(
                      controller: costPricePkgCtrl,
                      placeholder: const Text('Cost ₦'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ShadInput(
                      controller: sellPricePkgCtrl,
                      placeholder: const Text('Sell ₦'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              const Text(
                'ITEM PRICING (Loose)',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.blue,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: ShadInput(
                      controller: costPriceItemCtrl,
                      placeholder: const Text('Cost ₦'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ShadInput(
                      controller: sellPriceItemCtrl,
                      placeholder: const Text('Sell ₦'),
                      keyboardType: TextInputType.number,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              ShadButton(
                width: double.infinity,
                onPressed: isLoading.value ? null : submit,
                child: isLoading.value
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Save Product'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 2. ADD STOCK DIALOG (Delegated to Triggers)
// ============================================================================
class AddStockDialog extends HookConsumerWidget {
  const AddStockDialog({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsStreamProvider);
    final products = productsAsync.value ?? [];
    final selectedProduct = useState<ProductModel?>(null);

    final packagesCtrl = useTextEditingController(text: '0');
    final looseItemsCtrl = useTextEditingController(text: '0');
    final costPerPackageCtrl = useTextEditingController();
    final costPerItemCtrl = useTextEditingController();
    final notesCtrl = useTextEditingController();
    final showNotes = useState(false);
    final isLoading = useState(false);

    final user = ref.watch(authStateProvider).value;
    final storeId = ref.watch(currentStoreIdProvider);

    void submit() async {
      if (selectedProduct.value == null) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text('Select a product first.'),
          ),
        );
        return;
      }
      if (storeId == null) return;

      isLoading.value = true;
      try {
        final p = selectedProduct.value!;
        final inventoryUseCases = ref.read(inventoryUseCasesProvider);

        await inventoryUseCases.addStock(
          storeId: storeId,
          productId: p.id!,
          packages: int.tryParse(packagesCtrl.text) ?? 0,
          looseItems: int.tryParse(looseItemsCtrl.text) ?? 0,
          costPerPackage:
              int.tryParse(costPerPackageCtrl.text) ?? p.costPricePerPackage,
          costPerItem: int.tryParse(costPerItemCtrl.text) ?? p.costPricePerItem,
          recordedBy: user?.id ?? '',
          notes: showNotes.value ? notesCtrl.text : null,
        );

        if (context.mounted) {
          context.pop();
          ShadToaster.of(
            context,
          ).show(const ShadToast(description: Text('Inventory stock updated')));
        }
      } catch (e) {
        if (context.mounted) {
          ShadToaster.of(
            context,
          ).show(ShadToast.destructive(description: Text('Error: $e')));
        }
      } finally {
        isLoading.value = false;
      }
    }

    return _BaseDialog(
      title: 'Add Inventory',
      subtitle: 'Restock an existing product.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Select Product',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          ShadSelect<ProductModel>(
            placeholder: const Text('Choose an item...'),
            initialValue: selectedProduct.value,
            onChanged: (val) => selectedProduct.value = val,
            options: products
                .map((p) => ShadOption(value: p, child: Text(p.name)))
                .toList(),
            selectedOptionBuilder: (context, value) => Text(
              value.name,
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Packages',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: packagesCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cost/Package',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: costPerPackageCtrl,
                      placeholder: const Text('₦0'),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Loose Items',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: looseItemsCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Cost/Item',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: costPerItemCtrl,
                      placeholder: const Text('₦0'),
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text(
                'Add Notes?',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              const Spacer(),
              ShadSwitch(
                value: showNotes.value,
                onChanged: (v) => showNotes.value = v,
              ),
            ],
          ),
          if (showNotes.value) ...[
            const SizedBox(height: 8),
            ShadInput(
              controller: notesCtrl,
              placeholder: const Text('Enter notes here...'),
            ),
          ],
          const SizedBox(height: 24),
          ShadButton(
            width: double.infinity,
            onPressed: isLoading.value ? null : submit,
            child: isLoading.value
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Update Stock'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// 7. SALE DETAILS DIALOG
// ============================================================================
class SaleDetailsDialog extends HookConsumerWidget {
  final int saleId;
  final String time;
  final double totalAmount;
  final List<Map<String, dynamic>> lineItems;
  final String? notes;
  final int isVoided;

  const SaleDetailsDialog({
    super.key,
    required this.saleId,
    required this.time,
    required this.totalAmount,
    required this.lineItems,
    this.notes,
    this.isVoided = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    void handleVoid() async {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Void'),
          content: const Text(
            'Voiding creates a compensating entry. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Void Sale',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        ),
      );

      if (confirm == true) {
        try {
          final storeId = ref.read(currentStoreIdProvider);
          final user = ref.read(authStateProvider).value;
          if (storeId != null && user != null) {
            await ref
                .read(salesRepositoryProvider)
                .voidSale(saleId, storeId, user.id);
            if (context.mounted) {
              Navigator.pop(context); // close details dialog
              ShadToaster.of(
                context,
              ).show(const ShadToast(description: Text('Sale voided')));
            }
          }
        } catch (e) {
          if (context.mounted) {
            ShadToaster.of(context).show(
              ShadToast.destructive(description: Text('Failed to void: $e')),
            );
          }
        }
      }
    }

    return _BaseDialog(
      title: 'Sale #$saleId Details',
      subtitle: 'Recorded at $time',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.muted,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: lineItems.map((item) {
                final qty = item['qty'] as num;
                final name = item['name'] as String;
                final price = item['price'] as num;
                final total = qty * price;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Text(
                            '${qty}x',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(name, style: const TextStyle(fontSize: 14)),
                        ],
                      ),
                      Text(
                        '₦${total.toStringAsFixed(0)}',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total Paid',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              Text(
                '₦${totalAmount.toStringAsFixed(0)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          if (notes != null && notes!.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Notes',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              notes!,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ShadButton.outline(
                  onPressed: () => context.pop(),
                  child: const Text('Close'),
                ),
              ),
              if (isVoided == 0) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: ShadButton.destructive(
                    onPressed: handleVoid,
                    child: const Text('Void Sale'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// 8. RESTOCK DETAILS DIALOG
// ============================================================================
class RestockDetailsDialog extends HookConsumerWidget {
  final int entryId;
  final String productName;
  final String type;
  final int quantityAdded;
  final String time;
  final String? notes;
  final int isVoided;

  const RestockDetailsDialog({
    super.key,
    required this.entryId,
    required this.productName,
    required this.type,
    required this.quantityAdded,
    required this.time,
    this.notes,
    this.isVoided = 0,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    void handleVoid() async {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Confirm Void'),
          content: const Text(
            'Voiding creates a compensating entry. This cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Void'),
            ),
          ],
        ),
      );

      if (confirm == true && context.mounted) {
        try {
          // Implement voiding logic if needed in the future,
          // for now just close as requested by unified view
          // The history screen handles the void API call for sales currently,
          // but for restocks, we'll return the bool so caller handles it
          Navigator.pop(context, true);
        } catch (e) {
          if (context.mounted) {
            ShadToaster.of(context).show(
              ShadToast.destructive(description: Text('Error: $e')),
            );
          }
        }
      }
    }

    return _BaseDialog(
      title: 'Restock #$entryId Details',
      subtitle: 'Recorded at $time',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.muted,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Product', style: TextStyle(fontWeight: FontWeight.w500)),
                    Text(productName),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Entry Type', style: TextStyle(fontWeight: FontWeight.w500)),
                    Text(type.toUpperCase()),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Qty Added', style: TextStyle(fontWeight: FontWeight.w500)),
                    Text(
                      '+$quantityAdded',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (notes != null && notes!.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Text(
              'Notes',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 4),
            Text(
              notes!,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: ShadButton.outline(
                  onPressed: () => context.pop(),
                  child: const Text('Close'),
                ),
              ),
              if (isVoided == 0) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: ShadButton.destructive(
                    onPressed: handleVoid,
                    child: const Text('Void Restock'),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// 9. EDIT PRODUCT DIALOG
// ============================================================================
class EditProductDialog extends HookConsumerWidget {
  final ProductModel product;

  const EditProductDialog({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final formKey = useMemoized(() => GlobalKey<FormState>());
    final isSaving = useState(false);

    // Initial values
    final sellPkgCtrl = useTextEditingController(text: product.sellingPricePerPackage.toString());
    final sellItemCtrl = useTextEditingController(text: product.sellingPricePerItem.toString());

    Future<void> submit() async {
      if (!formKey.currentState!.validate()) return;
      isSaving.value = true;

      try {
        final updatedProduct = product.copyWith(
          sellingPricePerPackage: int.parse(sellPkgCtrl.text),
          sellingPricePerItem: int.parse(sellItemCtrl.text),
        );

        await ref.read(productRepositoryProvider).updateProduct(updatedProduct);

        if (context.mounted) {
          ShadToaster.of(context).show(
            const ShadToast(description: Text('Prices updated successfully')),
          );
          Navigator.pop(context);
        }
      } catch (e) {
        if (context.mounted) {
          ShadToaster.of(context).show(
            ShadToast.destructive(description: Text('Failed to update: $e')),
          );
        }
      } finally {
        isSaving.value = false;
      }
    }

    return _BaseDialog(
      title: 'Edit Pricing',
      subtitle: product.name,
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Selling Price / Package (₦)',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            ShadInputFormField(
              controller: sellPkgCtrl,
              keyboardType: TextInputType.number,
              validator: (v) => v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 16),
            const Text(
              'Selling Price / Item (₦)',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            ShadInputFormField(
              controller: sellItemCtrl,
              keyboardType: TextInputType.number,
              validator: (v) => v.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                ShadButton.outline(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
                const SizedBox(width: 16),
                ShadButton(
                  onPressed: isSaving.value ? null : submit,
                  child: isSaving.value
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Save Prices'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
