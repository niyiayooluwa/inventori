/// {@template router_file}
/// The application's centralised navigation configuration using GoRouter.
///
/// Layer: **Presentation** — This file belongs to the presentation layer as it 
/// dictates the navigation flow and UI presentation based on state.
/// 
/// Responsibilities:
///   - Define all valid routes within the application.
///   - Guard routes using the global redirect based on authentication state and user role.
///   - Intercept initial app launch to show Splash or Onboarding screens.
///
/// Relationships:
///   - Listens to [authProvider] for the current user's session and role.
///   - Listens to [firstLaunchProvider] to determine if onboarding should be shown.
/// {@endtemplate}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:inventori/core/constants/route_constants.dart';
import 'package:inventori/core/constants/app_constants.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

import 'package:inventori/presentation/screens/splash_screen.dart';
import 'package:inventori/presentation/screens/onboarding_screen.dart';
import 'package:inventori/presentation/screens/login_screen.dart';
import 'package:inventori/presentation/screens/dashboard_screen.dart';
import 'package:inventori/presentation/screens/inventory_screen.dart';
import 'package:inventori/presentation/screens/pos_screen.dart';
import 'package:inventori/presentation/screens/history_screen.dart';
import 'package:inventori/presentation/screens/settings_screen.dart';

part 'router.g.dart';

/// The global key used to access the root navigator state.
/// 
/// This key allows for imperative navigation or context retrieval outside of 
/// the standard widget tree flow if ever necessary.
final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

/// {@template router_provider}
/// A Riverpod provider that creates and returns the application's [GoRouter] instance.
///
/// This provider manages the navigation state of the app. It auto-disposes 
/// by default but is generally kept alive by the app's root router configuration.
///
/// It listens to the [authProvider] to dynamically update routes based on 
/// authentication status and user roles. 
///
/// Dependencies:
///   - [authProvider] to check user login status and role.
///   - [firstLaunchProvider] to check if this is the app's very first launch.
///
/// Usage:
///   Passed to the `routerConfig` of a `MaterialApp.router`.
/// {@endtemplate}
@riverpod
GoRouter router(Ref ref) {
  // Watch the auth state to trigger a router rebuild whenever the user logs in, 
  // logs out, or is still loading their session.
  final authState = ref.watch(authProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    // Start at the splash screen to allow the app to initialize before showing content.
    initialLocation: RouteConstants.splash,
    
    /// Global redirect evaluated before every route change.
    /// 
    /// Checks authentication state, first-launch status, and user roles to route 
    /// the user securely.
    ///
    /// [context] — The router's BuildContext.
    /// [state] — Holds the destination URI and matched location.
    /// 
    /// Returns: A redirect path string, or null to allow the navigation through.
    redirect: (BuildContext context, GoRouterState state) async {
      // Pre-calculate destination flags for easier conditionals below.
      final isGoingToSplash = state.matchedLocation == RouteConstants.splash;
      final isGoingToLogin = state.matchedLocation == RouteConstants.login;
      final isGoingToOnboarding =
          state.matchedLocation == RouteConstants.onboarding;

      // If we are still fetching auth state, force the user to stay on the 
      // splash screen to prevent flashing unauthenticated UI.
      if (authState.isLoading) {
        return isGoingToSplash ? null : RouteConstants.splash;
      }

      // Handle the initial routing out of the splash screen.
      if (!authState.isLoading && isGoingToSplash) {
        // Await the first launch provider to see if we need to show onboarding.
        final isFirst = await ref.read(firstLaunchProvider.future);
        if (isFirst) return RouteConstants.onboarding;
        
        // If not first launch and no user session, they must log in.
        if (authState.user == null) return RouteConstants.login;
      }

      final isLoggedIn = authState.user != null;

      // Unauthenticated users attempting to access protected routes are 
      // forcefully redirected to the login screen.
      if (!isLoggedIn && !isGoingToLogin && !isGoingToOnboarding) {
        return RouteConstants.login;
      }

      // Authenticated users trying to access public screens (login, onboarding, splash) 
      // are redirected to the dashboard since they already have a session.
      if (isLoggedIn &&
          (isGoingToLogin || isGoingToOnboarding || isGoingToSplash)) {
        return RouteConstants.dashboard;
      }

      // Role-based guarding: Attendants cannot access certain screens.
      if (isLoggedIn && authState.user!.role == AppConstants.roleAttendant) {
        final restrictedRoutes = [
          RouteConstants.inventory,
          RouteConstants.settings,
        ];
        // Redirect unauthorized attendants back to the dashboard.
        if (restrictedRoutes.contains(state.matchedLocation)) {
          return RouteConstants.dashboard;
        }
      }

      // No redirect needed — allow navigation to proceed.
      return null;
    },
    routes: <RouteBase>[
      /// '/splash' — Displays the initial loading screen.
      GoRoute(
        path: RouteConstants.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      /// '/onboarding' — Displays the tutorial/welcome flow for first-time users.
      GoRoute(
        path: RouteConstants.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      /// '/login' — Displays the authentication entry point.
      GoRoute(
        path: RouteConstants.login,
        builder: (context, state) => const LoginScreen(),
      ),
      /// '/dashboard' — The primary landing page for authenticated users.
      GoRoute(
        path: RouteConstants.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
      /// '/inventory' — Displays product stock and management.
      /// Restricted to admins.
      GoRoute(
        path: RouteConstants.inventory,
        builder: (context, state) => const InventoryScreen(),
      ),
      /// '/pos' — Point of Sale screen for ringing up transactions.
      GoRoute(
        path: RouteConstants.pos,
        builder: (context, state) => const PosScreen(),
      ),
      /// '/history' — Displays past transactions and records.
      GoRoute(
        path: RouteConstants.history,
        builder: (context, state) => const HistoryScreen(),
      ),
      /// '/settings' — App configuration and user preferences.
      /// Restricted to admins.
      GoRoute(
        path: RouteConstants.settings,
        builder: (context, state) => const SettingsScreen(),
      ),
    ],
  );
}
