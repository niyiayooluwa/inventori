/// {@template dashboard_screen}
/// The main dashboard screen of the application.
/// 
/// Layer: **Presentation** — this widget is responsible for presenting the
/// main menu options to the user based on their authentication role.
///
/// Responsibilities:
///   - Display a welcome message using the current user's name.
///   - Provide navigation to various sections (POS, History, Inventory, Settings).
///   - Conditionally render admin features based on the user's role.
///   - Handle user logout via [authProvider].
///
/// What it does NOT do:
///   - It does not manage authentication state directly; it watches [authProvider].
///   - It does not define the routes; it relies on [go_router] and [RouteConstants].
///
/// Related files:
///   - [authProvider]: Provides the current [User] and handles logout.
///   - [RouteConstants]: Contains the route path strings used for navigation.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/core/constants/route_constants.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

/// The main dashboard screen of the application.
/// 
/// This screen serves as the primary navigation hub after a user logs in.
/// It displays the user's name and provides access to different sections
/// of the application based on the user's role (e.g., Point of Sale,
/// Transaction History, Inventory, Settings).
class DashboardScreen extends ConsumerWidget {
  /// Creates a new [DashboardScreen] widget.
  ///
  /// The [key] parameter is optional and used to control how one widget
  /// replaces another widget in the tree.
  const DashboardScreen({super.key});

  /// Describes the part of the user interface represented by this widget.
  /// 
  /// The [context] argument contains information about the location in the
  /// tree at which this widget is being built. The [ref] argument allows
  /// the widget to interact with Riverpod providers.
  /// 
  /// Returns a [Widget] that represents the dashboard UI.
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the authentication provider to get the currently logged-in user.
    final user = ref.watch(authProvider).user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              // Trigger the logout process from the auth provider.
              ref.read(authProvider.notifier).logout();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              // Safely handle null user or name in case the state is temporarily invalid.
              'Welcome, ${user?.name ?? ''}',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),

            Wrap(
              spacing: 16,
              runSpacing: 16,
              alignment: WrapAlignment.center,
              children: [
                _buildMenuCard(
                  context,
                  title: 'Point of Sale',
                  icon: Icons.point_of_sale,
                  route: RouteConstants.pos,
                ),
                _buildMenuCard(
                  context,
                  title: 'Transaction History',
                  icon: Icons.history,
                  route: RouteConstants.history,
                ),
                // Only display administrative options if the user has the 'owner' role.
                if (user?.role == 'owner') ...[
                  _buildMenuCard(
                    context,
                    title: 'Inventory',
                    icon: Icons.inventory,
                    route: RouteConstants.inventory,
                  ),
                  _buildMenuCard(
                    context,
                    title: 'Settings',
                    icon: Icons.settings,
                    route: RouteConstants.settings,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Helper method to build a navigation menu card.
  /// 
  /// Parameters:
  ///   [context] - The build context, required for GoRouter navigation.
  ///   [title]   - The label displayed under the icon.
  ///   [icon]    - The [IconData] representing the menu option.
  ///   [route]   - The route path string to navigate to when tapped.
  /// 
  /// Returns: A [Widget] representing a tappable card that navigates to [route].
  Widget _buildMenuCard(
    BuildContext context, {
    required String title,
    required IconData icon,
    required String route,
  }) {
    return GestureDetector(
      onTap: () => context.push(route),
      child: ShadCard(
        width: 150,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48, color: Colors.deepPurple),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }
}
