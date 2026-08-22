import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:inventori/presentation/widgets/app_dialogs.dart';
import 'package:inventori/domain/models/activity_entry.dart';

class HistoryScreen extends HookConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = ShadTheme.of(context).textTheme;
    final colorScheme = ShadTheme.of(context).colorScheme;

    final searchQuery = useState<String>('');
    final filterType = useState<String>('all'); // 'all', 'sale', 'restock'

    // Watch streams
    final salesAsync = ref.watch(salesStreamProvider);
    final stockEntriesAsync = ref.watch(stockEntriesStreamProvider);
    final productsAsync = ref.watch(productsStreamProvider);

    final isLoading =
        salesAsync.isLoading ||
        stockEntriesAsync.isLoading ||
        productsAsync.isLoading;

    List<ActivityEntry> entries = [];
    if (salesAsync.hasValue &&
        stockEntriesAsync.hasValue &&
        productsAsync.hasValue) {
      final sales = salesAsync.value ?? [];
      final stockEntries = stockEntriesAsync.value ?? [];
      final products = productsAsync.value ?? [];

      for (final sale in sales) {
        entries.add(SaleActivity(sale));
      }

      for (final entry in stockEntries) {
        final product = products.firstWhere(
          (p) => p.id == entry.productId,
          orElse: () => products.first,
        );
        final productName = product.id == entry.productId
            ? product.name
            : 'Unknown Product';
        final packageType = product.id == entry.productId
            ? product.packageType
            : 'Package';
        final itemsPerPackage = product.id == entry.productId
            ? product.itemsPerPackage
            : 1;

        entries.add(
          RestockActivity(
            entry: entry,
            productName: productName,
            packageType: packageType,
            itemsPerPackage: itemsPerPackage,
          ),
        );
      }

      // Sort descending by timestamp
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));

      // Apply filters
      if (filterType.value == 'sale') {
        entries = entries.whereType<SaleActivity>().toList();
      } else if (filterType.value == 'restock') {
        entries = entries.whereType<RestockActivity>().toList();
      }

      // Apply search
      if (searchQuery.value.isNotEmpty) {
        final q = searchQuery.value.toLowerCase();
        entries = entries.where((e) {
          if (e is SaleActivity) {
            return e.sale.id.toString().contains(q) ||
                e.sale.totalAmount.toString().contains(q);
          } else if (e is RestockActivity) {
            return e.productName.toLowerCase().contains(q);
          }
          return false;
        }).toList();
      }
    }

    // Group by Date
    final groupedEntries = <DateTime, List<ActivityEntry>>{};
    for (final e in entries) {
      final date = DateUtils.dateOnly(e.timestamp);
      groupedEntries.putIfAbsent(date, () => []).add(e);
    }

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Activity',
                    style: textTheme.h4.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ShadInput(
                    placeholder: const Text('Search sales, restocks...'),
                    onChanged: (v) => searchQuery.value = v,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _FilterChip(
                        label: 'All',
                        isSelected: filterType.value == 'all',
                        onTap: () => filterType.value = 'all',
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Sales',
                        isSelected: filterType.value == 'sale',
                        onTap: () => filterType.value = 'sale',
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        label: 'Restocks',
                        isSelected: filterType.value == 'restock',
                        onTap: () => filterType.value = 'restock',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()),
            )
          else if (entries.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Text(
                  'No activity found.',
                  style: TextStyle(color: colorScheme.mutedForeground),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final date = groupedEntries.keys.elementAt(index);
                final dayEntries = groupedEntries[date]!;
                return _DateGroup(date: date, entries: dayEntries);
              }, childCount: groupedEntries.length),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.primary : colorScheme.muted,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? colorScheme.primaryForeground
                : colorScheme.foreground,
            fontSize: 14,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}

class _DateGroup extends StatelessWidget {
  final DateTime date;
  final List<ActivityEntry> entries;

  const _DateGroup({required this.date, required this.entries});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final yesterday = today.subtract(const Duration(days: 1));

    String datePrefix = '';
    if (date == today) {
      datePrefix = 'TODAY · ';
    } else if (date == yesterday) {
      datePrefix = 'YESTERDAY · ';
    }

    final dateStr =
        '${_weekDay(date.weekday)}, ${_month(date.month)} ${date.day}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$datePrefix$dateStr'.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colorScheme.mutedForeground,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 12),
          for (final e in entries)
            if (e is SaleActivity)
              _SaleCard(activity: e)
            else if (e is RestockActivity)
              _RestockCard(activity: e),
        ],
      ),
    );
  }

  String _weekDay(int w) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[w - 1];
  }

  String _month(int m) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return months[m - 1];
  }
}

class _SaleCard extends HookConsumerWidget {
  final SaleActivity activity;

  const _SaleCard({required this.activity});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final sale = activity.sale;
    final formattedTime = TimeOfDay.fromDateTime(
      activity.timestamp,
    ).format(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () async {
          final lineItems = await ref
              .read(salesRepositoryProvider)
              .getSaleLineItems(sale.id!);
          if (!context.mounted) return;
          final mappedLineItems = lineItems
              .map(
                (item) => {
                  'name': item.productName,
                  'qty': item.quantitySold,
                  'price': item.sellingPrice,
                },
              )
              .toList();

          showDialog(
            context: context,
            builder: (context) => SaleDetailsDialog(
              saleId: sale.id!,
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
            border: Border.all(color: colorScheme.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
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
                      Row(
                        children: [
                          if (activity.isVoided)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _VoidBadge(),
                            ),
                          Text(
                            'Sale #${sale.id}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: activity.isVoided
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        formattedTime,
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                '₦${sale.totalAmount}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  decoration: activity.isVoided
                      ? TextDecoration.lineThrough
                      : null,
                  color: activity.isVoided
                      ? colorScheme.mutedForeground
                      : colorScheme.foreground,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RestockCard extends HookConsumerWidget {
  final RestockActivity activity;

  const _RestockCard({required this.activity});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final entry = activity.entry;
    final formattedTime = TimeOfDay.fromDateTime(
      activity.timestamp,
    ).format(context);

    String addedStr = '';
    if (entry.entryType == 'package') {
      addedStr = '+${entry.quantityAdded} ${activity.packageType}s';
    } else {
      addedStr = '+${entry.quantityAdded} pcs';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () async {
          final shouldVoid = await showDialog<bool>(
            context: context,
            builder: (context) => RestockDetailsDialog(
              entryId: entry.id!,
              productName: activity.productName,
              type: entry.entryType,
              quantityAdded: entry.quantityAdded,
              time: formattedTime,
              notes: entry.notes,
              isVoided: entry.isVoided,
            ),
          );
          
          if (shouldVoid == true && context.mounted) {
            try {
              final user = ref.read(authStateProvider).value;
              final storeId = ref.read(currentStoreIdProvider);
              if (storeId == null || user == null) return;
              
              await ref
                  .read(inventoryUseCasesProvider)
                  .voidStockEntry(
                    storeId: storeId, 
                    entry: entry, 
                    recordedBy: user.id
                  );
                  
              ShadToaster.of(context).show(
                const ShadToast(description: Text('Restock voided')),
              );
            } catch (e) {
              ShadToaster.of(context).show(
                ShadToast.destructive(description: Text('Error: $e')),
              );
            }
          }
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.background,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colorScheme.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.muted,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.inventory_2_rounded,
                      size: 20,
                      color: colorScheme.foreground,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (activity.isVoided)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: _VoidBadge(),
                            ),
                          Text(
                            'Restock',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              decoration: activity.isVoided
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '$formattedTime • ${activity.productName}',
                        style: TextStyle(
                          fontSize: 12,
                          color: colorScheme.mutedForeground,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Text(
                addedStr,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: activity.isVoided
                      ? colorScheme.mutedForeground
                      : Colors.green.shade600,
                  decoration: activity.isVoided
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoidBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: colorScheme.muted,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        'VOIDED',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: colorScheme.mutedForeground,
        ),
      ),
    );
  }
}
