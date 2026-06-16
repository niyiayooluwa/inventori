/// {@template dashboard_screen}
/// The main dashboard screen of the application.
///
/// Layer: **Presentation**
///
/// This screen serves as the primary hub after login. It displays:
/// - Key metrics (gross sales, profit, transaction count)
/// - Active alerts (low stock, expiry warnings)
/// - Segmented navigation between Overview, Stock, History, and Settings
/// - An expandable FAB for quick actions (Add Stock, Record Sale)
///
/// Uses hooks for local state and Riverpod for global state.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/ui_providers.dart';
import 'package:inventori/presentation/widgets/segmented_control.dart';
import 'package:inventori/presentation/widgets/metric_card.dart';
import 'package:inventori/presentation/widgets/alert_card.dart';
import 'package:inventori/presentation/widgets/fab_menu.dart';
import 'package:inventori/data/models/product_model.dart';
import 'package:inventori/data/models/sale_model.dart';
import 'package:inventori/data/models/alert_model.dart';

/// The dashboard screen widget.
///
/// Uses hooks for UI state management and Riverpod for global state.
class DashboardScreen extends HookConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- Global State ---
    final user = ref.watch(authProvider).user;
    final selectedTab = ref.watch(selectedTabProvider);

    // --- Local State ---
    final isLoading = useState(true);
    final grossSales = useState(0);
    final profit = useState(0);
    final transactionCount = useState(0);
    final products = useState<List<ProductModel>>([]);
    final recentSales = useState<List<SaleModel>>([]);
    final alerts = useState<List<AlertModel>>([]);

    // --- Side effect: Load dashboard data ---
    useEffect(() {
      final future = Future.wait([
        ref.read(productRepositoryProvider).getActiveProducts(),
        ref
            .read(salesRepositoryProvider)
            .getSalesForDay(DateTime.now().toIso8601String().substring(0, 10)),
        ref.read(alertsRepositoryProvider).getUnreadAlerts(),
      ]);

      future.then((results) {
        products.value = results[0] as List<ProductModel>;
        recentSales.value = results[1] as List<SaleModel>;
        alerts.value = results[2] as List<AlertModel>;

        // Calculate metrics from sales data
        int totalSales = 0;
        int totalProfit = 0;
        for (final sale in recentSales.value) {
          totalSales += sale.totalAmount;
          totalProfit += sale.profit;
        }
        grossSales.value = totalSales;
        profit.value = totalProfit;
        transactionCount.value = recentSales.value.length;

        isLoading.value = false;
      });

      return null;
    }, const []);

    // --- Helpers ---
    void dismissAlert(int alertId) {
      // Remove from local state
      alerts.value = alerts.value.where((a) => a.id != alertId).toList();
      // Mark as read in the database (fire and forget)
      ref.read(alertsRepositoryProvider).markAsRead(alertId);
    }

    // --- Build ---
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Inventori'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            onPressed: () {
              ref.read(authProvider.notifier).logout();
            },
            tooltip: 'Sign Out',
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              // Segmented Control
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SegmentedControl(
                  tabs: {
                    AppTab.overview: 'Overview',
                    AppTab.stock: 'Stock',
                    AppTab.history: 'History',
                    if (user?.role == 'owner') AppTab.settings: 'Settings',
                  },
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: _tabIndex(selectedTab),
                  children: [
                    _buildOverview(
                      context,
                      isLoading: isLoading.value,
                      grossSales: grossSales.value,
                      profit: profit.value,
                      transactionCount: transactionCount.value,
                      alerts: alerts.value,
                      onDismissAlert: dismissAlert,
                      ref: ref,
                    ),
                    _buildStockView(
                      context,
                      isLoading: isLoading.value,
                      products: products.value,
                    ),
                    _buildHistoryView(
                      context,
                      isLoading: isLoading.value,
                      sales: recentSales.value,
                    ),
                    if (user?.role == 'owner') _buildSettingsView(context, ref),
                  ],
                ),
              ),
            ],
          ),
          // Floating Action Button
          const Positioned(bottom: 24, right: 24, child: FabMenu()),
        ],
      ),
    );
  }

  /// Maps [AppTab] to an index for [IndexedStack].
  int _tabIndex(AppTab tab) {
    switch (tab) {
      case AppTab.overview:
        return 0;
      case AppTab.stock:
        return 1;
      case AppTab.history:
        return 2;
      case AppTab.settings:
        return 3;
    }
  }

  // --- View Builders ---

  /// Builds the Overview tab.
  Widget _buildOverview(
    BuildContext context, {
    required bool isLoading,
    required int grossSales,
    required int profit,
    required int transactionCount,
    required List<AlertModel> alerts,
    required void Function(int) onDismissAlert,
    required WidgetRef ref,
  }) {
    if (isLoading) {
      return Center(
        child: SpinKitRipple(
          color: ShadTheme.of(context).colorScheme.primary,
          size: 50.0,
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome
          Text(
            'Good ${_getTimeOfDay()}, ${ref.read(authProvider).user?.name ?? ''}',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF52525B),
            ),
          ),
          const SizedBox(height: 16),

          // Metrics Grid
          Row(
            children: [
              Expanded(
                child: MetricCard(
                  label: 'Gross Sales',
                  value: _formatCurrency(grossSales),
                  icon: Icons.bar_chart_rounded,
                  subtitle: '$transactionCount transactions',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: MetricCard(
                  label: 'Est. Profit',
                  value: _formatCurrency(profit),
                  icon: Icons.trending_up_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Alerts Section
          if (alerts.isNotEmpty) ...[
            const Text(
              'Needs Attention',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF18181B),
              ),
            ),
            const SizedBox(height: 12),
            ...alerts.map(
              (alert) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _buildAlertCard(alert, onDismissAlert),
              ),
            ),
            const SizedBox(height: 24),
          ],

          // Quick Stats
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE4E4E7)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildQuickStat('Today', _formatCurrency(grossSales), '+12%'),
                _buildQuickStat(
                  'This Week',
                  _formatCurrency(grossSales * 7),
                  '+8%',
                ),
                _buildQuickStat(
                  'This Month',
                  _formatCurrency(grossSales * 30),
                  '+5%',
                ),
              ],
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  /// Builds the Stock tab.
  Widget _buildStockView(
    BuildContext context, {
    required bool isLoading,
    required List<ProductModel> products,
  }) {
    if (isLoading) {
      return Center(
        child: SpinKitRipple(
          color: ShadTheme.of(context).colorScheme.primary,
          size: 50.0,
        ),
      );
    }

    if (products.isEmpty) {
      return const Center(child: Text('No products in inventory.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Inventory',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF18181B),
            ),
          ),
          const SizedBox(height: 12),
          ...products.map((product) => _buildStockItem(product)),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  /// Builds the History tab.
  Widget _buildHistoryView(
    BuildContext context, {
    required bool isLoading,
    required List<SaleModel> sales,
  }) {
    if (isLoading) {
      return Center(
        child: SpinKitRipple(
          color: ShadTheme.of(context).colorScheme.primary,
          size: 50.0,
        ),
      );
    }

    if (sales.isEmpty) {
      return const Center(child: Text('No transactions recorded today.'));
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Today\'s Transactions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF18181B),
            ),
          ),
          const SizedBox(height: 12),
          ...sales.map((sale) => _buildTransaction(sale)),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  /// Builds the Settings tab (owner only).
  Widget _buildSettingsView(BuildContext context, WidgetRef ref) {
    final user = ref.read(authProvider).user;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // User Profile
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F8F9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE4E4E7)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      user?.name.substring(0, 2).toUpperCase() ?? '??',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                        color: Color(0xFF18181B),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user?.name ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Color(0xFF18181B),
                      ),
                    ),
                    Text(
                      user?.role ?? '',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Preferences
          const Text(
            'Preferences',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: Color(0xFF71717A),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 8),

          _buildSettingsItem(
            icon: Icons.shield_outlined,
            label: 'Alert Thresholds',
            onTap: () {
              // TODO: Show threshold modal
            },
          ),
          _buildSettingsItem(
            icon: Icons.person_add_rounded,
            label: 'Add Attendant',
            onTap: () {
              // TODO: Show add attendant modal
            },
          ),
          _buildSettingsItem(
            icon: Icons.lock_reset_rounded,
            label: 'Reset PIN',
            onTap: () {
              // TODO: Show reset PIN modal
            },
          ),
          _buildSettingsItem(
            icon: Icons.refresh_rounded,
            label: 'Sync Data to Cloud',
            onTap: () {
              // TODO: Trigger sync
            },
          ),
          const SizedBox(height: 16),

          // Logout
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFFECACA)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: ShadButton.outline(
              onPressed: () {
                ref.read(authProvider.notifier).logout();
              },
              width: double.infinity,
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.logout_rounded, size: 18),
                  SizedBox(width: 8),
                  Text('Sign Out'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // --- Helper Widgets ---

  /// Builds a settings list item.
  Widget _buildSettingsItem({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return ShadButton.outline(
      onPressed: onTap,
      width: double.infinity,
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF71717A)),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Color(0xFF18181B),
            ),
          ),
          const Spacer(),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: Color(0xFFA1A1AA),
          ),
        ],
      ),
    );
  }

  /// Builds an alert card from an [AlertModel].
  Widget _buildAlertCard(AlertModel alert, void Function(int) onDismiss) {
    // Determine if it's low stock or expiry based on the type
    final isLowStock = alert.type == 'low_stock';

    return AlertCard(
      title: isLowStock ? 'Low Stock' : 'Approaching Expiry',
      description: alert.message,
      icon: isLowStock ? Icons.warning_amber_rounded : Icons.calendar_today,
      color: isLowStock
          ? ShadTheme.of(alert as BuildContext).colorScheme.destructive
          : const Color(0xFFF59E0B),
      bgColor: isLowStock ? const Color(0xFFFEF2F2) : const Color(0xFFFFFBEB),
      onDismiss: () => onDismiss(alert.id!),
    );
  }

  /// Builds a stock item tile.
  Widget _buildStockItem(ProductModel product) {
    final isLow = product.currentQty <= product.lowStockThreshold;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF4F4F5))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: const TextStyle(
                  fontWeight: FontWeight.w500,
                  fontSize: 14,
                  color: Color(0xFF18181B),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '${_formatCurrency(product.sellingPrice)} / ${product.unit}',
                style: const TextStyle(fontSize: 12, color: Color(0xFF71717A)),
              ),
            ],
          ),
          Text(
            product.currentQty.toStringAsFixed(1),
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: isLow ? const Color(0xFFEF4444) : const Color(0xFF18181B),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a transaction tile.
  Widget _buildTransaction(SaleModel sale) {
    final time = sale.recordedAt.substring(11, 16); // HH:MM from ISO string

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Color(0xFFF4F4F5))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF4F4F5),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.receipt_rounded,
                  size: 16,
                  color: Color(0xFF18181B),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Sale #${sale.id}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      fontSize: 14,
                      color: Color(0xFF18181B),
                    ),
                  ),
                  Text(
                    '$time • ${sale.totalAmount ~/ 100 ~/ 1000} items', // Rough estimate
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF71717A),
                    ),
                  ),
                ],
              ),
            ],
          ),
          Text(
            _formatCurrency(sale.totalAmount),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: 14,
              color: Color(0xFF18181B),
            ),
          ),
        ],
      ),
    );
  }

  /// Builds a quick stat item.
  Widget _buildQuickStat(String label, String value, String change) {
    final isPositive = change.startsWith('+');

    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: Color(0xFF71717A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF18181B),
          ),
        ),
        Text(
          change,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w500,
            color: isPositive
                ? const Color(0xFF10B981)
                : const Color(0xFFEF4444),
          ),
        ),
      ],
    );
  }

  // --- Helpers ---

  /// Formats kobo to naira.
  String _formatCurrency(int amountInKobo) {
    return '₦${(amountInKobo / 100).toStringAsFixed(0)}';
  }

  /// Returns a greeting based on the current time.
  String _getTimeOfDay() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'morning';
    if (hour < 17) return 'afternoon';
    return 'evening';
  }
}
