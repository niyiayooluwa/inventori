import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';

import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

class _ReceivingItem {
  final ProductModel product;
  int packages;
  int looseItems;
  int costPerPackage;
  int costPerItem;
  String? notes;

  _ReceivingItem({
    required this.product,
    this.packages = 0,
    this.looseItems = 0,
    required this.costPerPackage,
    required this.costPerItem,
    this.notes,
  });
}

class ReceivingSessionScreen extends HookConsumerWidget {
  final ProductModel? initialProduct;

  const ReceivingSessionScreen({super.key, this.initialProduct});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    // State
    final sessionItems = useState<List<_ReceivingItem>>([]);
    final isLoading = useState(false);
    final user = ref.watch(authStateProvider).value;

    // Handle initial product
    useEffect(() {
      if (initialProduct != null && sessionItems.value.isEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _showAddProductSheet(context, ref, sessionItems, initialProduct);
        });
      }
      return null;
    }, [initialProduct]);

    int totalCost = 0;
    for (final item in sessionItems.value) {
      totalCost +=
          (item.packages * item.costPerPackage) +
          (item.looseItems * item.costPerItem);
    }

    Future<void> submitAll() async {
      if (sessionItems.value.isEmpty) return;
      if (user?.id == null) return;

      isLoading.value = true;
      try {
        final inventoryUseCases = ref.read(inventoryUseCasesProvider);

        for (final item in sessionItems.value) {
          final storeId = ref.read(currentStoreIdProvider) ?? 0;
          await inventoryUseCases.addStock(
            storeId: storeId,
            productId: item.product.id!,
            packages: item.packages,
            looseItems: item.looseItems,
            costPerPackage: item.costPerPackage,
            costPerItem: item.costPerItem,
            recordedBy: user!.id,
            notes: item.notes,
          );
        }

        if (context.mounted) {
          context.pop();
          ShadToaster.of(context).show(
            ShadToast(
              description: Text(
                '${sessionItems.value.length} products restocked',
              ),
            ),
          );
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

    return Scaffold(
      backgroundColor: colorScheme.background,
      appBar: AppBar(
        backgroundColor: colorScheme.background,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: colorScheme.foreground),
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Receiving Session',
              style: textTheme.h4.copyWith(fontSize: 18),
            ),
            Text(
              'Add products, then confirm all.',
              style: TextStyle(
                color: colorScheme.mutedForeground,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: sessionItems.value.isEmpty
                ? Center(
                    child: Text(
                      'No products in session.',
                      style: TextStyle(color: colorScheme.mutedForeground),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: sessionItems.value.length,
                    itemBuilder: (context, index) {
                      final item = sessionItems.value[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        color: colorScheme.card,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: colorScheme.border),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: InkWell(
                          onTap: () {
                            _showAddProductSheet(
                              context,
                              ref,
                              sessionItems,
                              item.product,
                              existingItem: item,
                            );
                          },
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.product.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${item.packages} packages + ${item.looseItems} loose',
                                        style: TextStyle(
                                          color: colorScheme.foreground,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Cost: ₦${item.costPerPackage}/pkg · ₦${item.costPerItem}/loose',
                                        style: TextStyle(
                                          color: colorScheme.mutedForeground,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.close),
                                  onPressed: () {
                                    sessionItems.value = List.from(
                                      sessionItems.value,
                                    )..removeAt(index);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: ShadButton.outline(
              width: double.infinity,
              onPressed: () =>
                  _showAddProductSheet(context, ref, sessionItems, null),
              child: const Text('+ Add Product to Session'),
            ),
          ),
          const SizedBox(height: 16),
          SafeArea(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colorScheme.border)),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('${sessionItems.value.length} products'),
                      Text(
                        '₦$totalCost total cost',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ShadButton(
                    width: double.infinity,
                    onPressed: sessionItems.value.isEmpty || isLoading.value
                        ? null
                        : submitAll,
                    child: isLoading.value
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Confirm All Restocks'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showAddProductSheet(
    BuildContext context,
    WidgetRef ref,
    ValueNotifier<List<_ReceivingItem>> sessionItems,
    ProductModel? initialProduct, {
    _ReceivingItem? existingItem,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: ShadTheme.of(context).colorScheme.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: _AddProductSheetContent(
            sessionItems: sessionItems,
            initialProduct: initialProduct,
            existingItem: existingItem,
          ),
        );
      },
    );
  }
}

class _AddProductSheetContent extends HookConsumerWidget {
  final ValueNotifier<List<_ReceivingItem>> sessionItems;
  final ProductModel? initialProduct;
  final _ReceivingItem? existingItem;

  const _AddProductSheetContent({
    required this.sessionItems,
    this.initialProduct,
    this.existingItem,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(productsStreamProvider);
    final products = productsAsync.value ?? [];

    // Filter out already added products unless we are editing one
    final availableProducts = products.where((p) {
      if (existingItem != null && p.id == existingItem!.product.id) return true;
      return !sessionItems.value.any((item) => item.product.id == p.id);
    }).toList();

    final selectedProduct = useState<ProductModel?>(
      existingItem?.product ?? initialProduct,
    );

    final pkgCtrl = useTextEditingController(
      text: existingItem?.packages.toString() ?? '',
    );
    final looseCtrl = useTextEditingController(
      text: existingItem?.looseItems.toString() ?? '',
    );
    final costPkgCtrl = useTextEditingController(
      text:
          existingItem?.costPerPackage.toString() ??
          selectedProduct.value?.costPricePerPackage.toString() ??
          '',
    );
    final costLooseCtrl = useTextEditingController(
      text:
          existingItem?.costPerItem.toString() ??
          selectedProduct.value?.costPricePerItem.toString() ??
          '',
    );
    final notesCtrl = useTextEditingController(text: existingItem?.notes ?? '');
    final showNotes = useState(
      existingItem?.notes != null && existingItem!.notes!.isNotEmpty,
    );

    // Update costs when product changes
    useEffect(() {
      if (selectedProduct.value != null && existingItem == null) {
        costPkgCtrl.text = selectedProduct.value!.costPricePerPackage
            .toString();
        costLooseCtrl.text = selectedProduct.value!.costPricePerItem.toString();
      }
      return null;
    }, [selectedProduct.value]);

    void submit() {
      if (selectedProduct.value == null) return;

      final packages = int.tryParse(pkgCtrl.text) ?? 0;
      final loose = int.tryParse(looseCtrl.text) ?? 0;

      if (packages == 0 && loose == 0) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text('Enter at least some quantity'),
          ),
        );
        return;
      }

      final newItem = _ReceivingItem(
        product: selectedProduct.value!,
        packages: packages,
        looseItems: loose,
        costPerPackage:
            int.tryParse(costPkgCtrl.text) ??
            selectedProduct.value!.costPricePerPackage,
        costPerItem:
            int.tryParse(costLooseCtrl.text) ??
            selectedProduct.value!.costPricePerItem,
        notes: showNotes.value ? notesCtrl.text : null,
      );

      final newList = List<_ReceivingItem>.from(sessionItems.value);
      if (existingItem != null) {
        final index = newList.indexWhere(
          (i) => i.product.id == existingItem!.product.id,
        );
        if (index != -1) {
          newList[index] = newItem;
        }
      } else {
        newList.add(newItem);
      }
      sessionItems.value = newList;
      Navigator.pop(context);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            existingItem != null ? 'Edit Item' : 'Add to Session',
            style: ShadTheme.of(context).textTheme.h4,
          ),
          const SizedBox(height: 16),

          if (existingItem == null && initialProduct == null) ...[
            const Text(
              'Product',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            ShadSelect<ProductModel>(
              placeholder: const Text('Select product...'),
              initialValue: selectedProduct.value,
              onChanged: (val) => selectedProduct.value = val,
              options: availableProducts
                  .map((p) => ShadOption(value: p, child: Text(p.name)))
                  .toList(),
              selectedOptionBuilder: (context, value) => Text(value.name),
            ),
            const SizedBox(height: 16),
          ] else ...[
            Text(
              'Product: ${selectedProduct.value?.name}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
          ],

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Packages',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: pkgCtrl,
                      keyboardType: TextInputType.number,
                      placeholder: const Text('0'),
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
                      'Loose Items',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: looseCtrl,
                      keyboardType: TextInputType.number,
                      placeholder: const Text('0'),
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
                      'Cost / Pkg (₦)',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: costPkgCtrl,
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
                      'Cost / Loose (₦)',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                    const SizedBox(height: 8),
                    ShadInput(
                      controller: costLooseCtrl,
                      keyboardType: TextInputType.number,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (!showNotes.value)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.add, size: 16),
                label: const Text('Add Note +'),
                onPressed: () => showNotes.value = true,
              ),
            )
          else ...[
            const Text('Notes', style: TextStyle(fontWeight: FontWeight.w500)),
            const SizedBox(height: 8),
            ShadInput(
              controller: notesCtrl,
              placeholder: const Text('Optional note...'),
              maxLines: 2,
            ),
          ],

          const SizedBox(height: 24),
          ShadButton(
            width: double.infinity,
            onPressed: submit,
            child: Text(
              existingItem != null ? 'Update Item' : 'Add to Session',
            ),
          ),
        ],
      ),
    );
  }
}
