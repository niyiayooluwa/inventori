import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:inventori/presentation/widgets/app_dialogs.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/sale_model.dart';

class HistoryScreen extends HookConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = ShadTheme.of(context).textTheme;
    final colorScheme = ShadTheme.of(context).colorScheme;

    // Fetch today's sales
    final todayIso = DateTime.now().toIso8601String().substring(0, 10);
    final salesAsync = ref.watch(salesFutureProvider(todayIso));
    final sales = salesAsync.value ?? [];

    return Scaffold(
      backgroundColor: Colors.transparent, // Background managed by Dashboard
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Text(
                'Transactions',
                style: textTheme.h4.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),

          if (salesAsync.isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (sales.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Text('No transactions for today.', style: TextStyle(color: colorScheme.mutedForeground)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final sale = sales[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _SaleItemCard(sale: sale),
                    );
                  },
                  childCount: sales.length,
                ),
              ),
            ),
          
          // Bottom padding for scroll clearance above the FAB
          const SliverToBoxAdapter(
            child: SizedBox(height: 80),
          ),
        ],
      ),
    );
  }
}

class _SaleItemCard extends HookConsumerWidget {
  final SaleModel sale;

  const _SaleItemCard({required this.sale});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    // Fetch line items for this specific sale
    final lineItemsFuture = useMemoized(() => ref.read(salesRepositoryProvider).getLineItemsForSale(sale.id!));
    final lineItemsSnapshot = useFuture(lineItemsFuture);
    final lineItems = lineItemsSnapshot.data ?? [];

    // Calculate total items sold
    final itemsCount = lineItems.fold<double>(0, (sum, item) => sum + item.quantitySold);
    
    // Format time
    String formattedTime = '';
    try {
      final dateTime = DateTime.parse(sale.recordedAt);
      formattedTime = TimeOfDay.fromDateTime(dateTime).format(context);
    } catch (_) {
      formattedTime = sale.recordedAt;
    }

    return InkWell(
      onTap: () {
        if (lineItems.isEmpty) return; // Wait until loaded

        // Map SaleLineItemModel to the generic Map expected by the dialog
        final mappedLineItems = lineItems.map((item) => {
          'name': item.productName,
          'qty': item.quantitySold,
          'price': item.sellingPrice,
        }).toList();

        showDialog(
          context: context,
          builder: (context) => SaleDetailsDialog(
            saleId: '#${sale.id}',
            time: formattedTime,
            totalAmount: sale.totalAmount.toDouble(),
            lineItems: mappedLineItems,
          ),
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.background,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.border,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Left side: Icon, Sale ID, Time
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: colorScheme.muted,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.receipt_long_rounded,
                    size: 20,
                    color: colorScheme.foreground,
                  ),
                ),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Sale #${sale.id}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$formattedTime • ${itemsCount.toStringAsFixed(itemsCount.truncateToDouble() == itemsCount ? 0 : 1)} items',
                      style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.mutedForeground,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            
            // Right side: Total Amount and Tap hint
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${sale.totalAmount}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                lineItemsSnapshot.connectionState == ConnectionState.waiting
                  ? const SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2))
                  : Text(
                      'TAP TO VIEW',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                        color: colorScheme.mutedForeground,
                      ),
                    ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
