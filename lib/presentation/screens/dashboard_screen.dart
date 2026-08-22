import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/app_providers.dart';

// Import your existing screens to use in the tabs
import 'package:inventori/presentation/screens/inventory_screen.dart';
import 'package:inventori/presentation/screens/history_screen.dart';
import 'package:inventori/presentation/screens/settings_screen.dart';

class DashboardScreen extends HookConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // UI State
    final activeTab = useState(0);
    final isFabOpen = useState(false);
    final fabAnimationController = useAnimationController(
      duration: const Duration(milliseconds: 250),
    );

    void toggleFab() {
      isFabOpen.value = !isFabOpen.value;
      if (isFabOpen.value) {
        fabAnimationController.forward();
      } else {
        fabAnimationController.reverse();
      }
    }

    void executeFabAction(String action) {
      toggleFab();
      if (action == 'pos') {
        context.push(RouteConstants.pos);
      } else if (action == 'stock') {
        context.push('/receiving-session');
      }
    }

    return Scaffold(
      backgroundColor: Colors
          .grey[50], // Very light background for contrast with white cards
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _buildHeader(context),
                _buildSegmentedControl(context, activeTab, ref),
                Expanded(
                  child: IndexedStack(
                    index: activeTab.value,
                    children: const [
                      _OverviewTab(),
                      InventoryScreen(),
                      HistoryScreen(),
                      SettingsScreen(),
                    ],
                  ),
                ),
              ],
            ),

            // FAB Backdrop Blur
            if (isFabOpen.value)
              GestureDetector(
                onTap: toggleFab,
                child: Container(
                  color: Colors.white.withValues(alpha: 0.6),
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: _buildExpandableFab(
        context,
        isFabOpen,
        fabAnimationController,
        toggleFab,
        executeFabAction,
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      decoration: BoxDecoration(
        color: colorScheme.background,
        border: Border(bottom: BorderSide(color: colorScheme.border)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                Icons.inventory_2_rounded,
                color: colorScheme.foreground,
                size: 24,
              ),
              const SizedBox(width: 8),
              Text(
                'Inventori',
                style: textTheme.h4.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          // Notification bell removed per request
        ],
      ),
    );
  }

  Widget _buildSegmentedControl(
    BuildContext context,
    ValueNotifier<int> activeTab,
    WidgetRef ref,
  ) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Container(
      color: colorScheme.background,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: colorScheme.muted,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            _buildTabButton(context, 'Overview', 0, activeTab),
            _buildTabButton(context, 'Stock', 1, activeTab),
            _buildTabButton(context, 'History', 2, activeTab),
            _buildTabButton(context, 'Settings', 3, activeTab),
          ],
        ),
      ),
    );
  }

  Widget _buildTabButton(
    BuildContext context,
    String label,
    int index,
    ValueNotifier<int> activeTab,
  ) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final isActive = activeTab.value == index;

    return Expanded(
      child: GestureDetector(
        onTap: () => activeTab.value = index,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isActive ? colorScheme.background : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
            boxShadow: isActive
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : [],
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isActive ? FontWeight.w600 : FontWeight.w500,
              color: isActive
                  ? colorScheme.foreground
                  : colorScheme.mutedForeground,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpandableFab(
    BuildContext context,
    ValueNotifier<bool> isFabOpen,
    AnimationController controller,
    VoidCallback toggleFab,
    Function(String) executeFabAction,
  ) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (isFabOpen.value) ...[
          _buildFabAction(
            context,
            'Add Stock',
            Icons.add_box_outlined,
            () => executeFabAction('stock'),
          ),
          const SizedBox(height: 12),
          _buildFabAction(
            context,
            'Record Sale',
            Icons.shopping_cart_outlined,
            () => executeFabAction('pos'),
          ),
          const SizedBox(height: 16),
        ],
        FloatingActionButton(
          backgroundColor: isFabOpen.value
              ? colorScheme.foreground.withValues(alpha: 0.9)
              : colorScheme.foreground,
          elevation: isFabOpen.value ? 0 : 4,
          onPressed: toggleFab,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(50),
          ),
          child: RotationTransition(
            turns: Tween(
              begin: 0.0,
              end: 0.125,
            ).animate(controller), // Rotates exactly 45 degrees to make an X
            child: Icon(
              Icons.add_rounded,
              color: colorScheme.background,
              size: 28,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFabAction(
    BuildContext context,
    String tooltip,
    IconData icon,
    VoidCallback onTap,
  ) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: colorScheme.background,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: colorScheme.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 4,
              ),
            ],
          ),
          child: Text(
            tooltip,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ),
        const SizedBox(width: 12),
        FloatingActionButton.small(
          heroTag: tooltip,
          backgroundColor: colorScheme.background,
          foregroundColor: colorScheme.foreground,
          elevation: 2,
          onPressed: onTap,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(50),
          ),
          child: Icon(icon, size: 20),
        ),
      ],
    );
  }
}

class _OverviewTab extends HookConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final timeframe = useState<String>('Daily');

    // For now, Overview analytics are calculated from the stream
    final salesAsync = ref.watch(salesStreamProvider);
    final sales = salesAsync.value ?? [];

    final now = DateTime.now();
    final validSales = sales.where((s) {
      if (s.isVoided != 0) return false;
      if (s.recordedAt == null) return false;
      
      final date = DateTime.parse(s.recordedAt!);
      if (timeframe.value == 'Daily') {
        return date.year == now.year && date.month == now.month && date.day == now.day;
      } else if (timeframe.value == 'Weekly') {
        // Last 7 days
        return now.difference(date).inDays <= 7;
      } else if (timeframe.value == 'Monthly') {
        return date.year == now.year && date.month == now.month;
      }
      return true;
    }).toList();

    final grossSales = validSales.fold<int>(
      0,
      (sum, sale) => sum + sale.totalAmount,
    );
    final estProfit = validSales.fold<int>(0, (sum, sale) => sum + sale.profit);
    final transCount = validSales.length;

    // Fetch active products to identify low stock alerts
    final productsAsync = ref.watch(productsStreamProvider);
    final products = productsAsync.value ?? [];

    final lowStockProducts = products
        .where((p) => p.currentTotalItems <= p.lowStockThresholdItems)
        .toList();

    // Calculate total inventory value based on cost price
    final totalInventoryValue = products.fold<int>(
      0,
      (sum, p) => sum + (p.currentTotalItems * p.costPricePerItem),
    );

    // Local state to allow dismissing alerts from the UI temporarily
    final dismissedAlerts = useState<Set<int>>({});
    final visibleAlerts = lowStockProducts
        .where((p) => !dismissedAlerts.value.contains(p.id!))
        .toList();

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(salesStreamProvider);
        ref.invalidate(productsStreamProvider);
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Timeframe Selector
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colorScheme.muted,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: ['Daily', 'Weekly', 'Monthly'].map((tf) {
                  final isSelected = timeframe.value == tf;
                  return Expanded(
                    child: InkWell(
                      onTap: () => timeframe.value = tf,
                      borderRadius: BorderRadius.circular(6),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? colorScheme.background
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Center(
                          child: Text(
                            tf,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: isSelected
                                  ? colorScheme.foreground
                                  : colorScheme.mutedForeground,
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 24),

            // Stat Cards
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Gross Sales',
                    '₦$grossSales',
                    '$transCount trans.',
                    Icons.bar_chart_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    context,
                    'Est. Profit',
                    '₦$estProfit',
                    'Via Cost',
                    Icons.trending_up_rounded,
                    isPositive: estProfit >= 0,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              context,
              'Inventory Value',
              '₦$totalInventoryValue',
              'Based on cost price',
              Icons.inventory_2_outlined,
            ),
            const SizedBox(height: 24),

            const Text(
              'Needs Attention',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(height: 12),

            // Alerts Container
            if (visibleAlerts.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 40),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: colorScheme.border,
                    style: BorderStyle.solid,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 24,
                      color: colorScheme.mutedForeground,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You\'re all caught up.',
                      style: TextStyle(
                        color: colorScheme.mutedForeground,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              for (final product in visibleAlerts)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _buildAlertCard(
                    context: context,
                    title: 'Low Stock',
                    message:
                        '${product.name} is down to ${product.currentTotalItems} pieces. Threshold is ${product.lowStockThresholdItems}.',
                    icon: Icons.warning_amber_rounded,
                    isDestructive: true,
                    onDismiss: () {
                      if (product.id != null) {
                        dismissedAlerts.value = {
                          ...dismissedAlerts.value,
                          product.id!,
                        };
                      }
                    },
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String title,
    String amount,
    String subtitle,
    IconData icon, {
    bool isPositive = false,
  }) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Container(
      height: 110,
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.mutedForeground,
                  letterSpacing: -0.2,
                ),
              ),
              Icon(icon, size: 16, color: colorScheme.mutedForeground),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                amount,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 10,
                  color: colorScheme.mutedForeground,
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAlertCard({
    required BuildContext context,
    required String title,
    required String message,
    required IconData icon,
    required bool isDestructive,
    required VoidCallback onDismiss,
  }) {
    final bgColor = isDestructive ? Colors.red.shade50 : Colors.amber.shade50;
    final borderColor = isDestructive
        ? Colors.red.shade200
        : Colors.amber.shade200;
    final fgColor = isDestructive ? Colors.red.shade700 : Colors.amber.shade700;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: fgColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: fgColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    fontSize: 13,
                    color: fgColor.withValues(alpha: 0.8),
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          InkWell(
            onTap: onDismiss,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(4.0),
              child: Icon(
                Icons.close,
                size: 16,
                color: fgColor.withValues(alpha: 0.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
