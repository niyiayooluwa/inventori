import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

import 'package:inventori/presentation/screens/splash_screen.dart';
import 'package:inventori/presentation/screens/onboarding_screen.dart';
import 'package:inventori/presentation/screens/login_screen.dart';
import 'package:inventori/presentation/screens/dashboard_screen.dart';
import 'package:inventori/presentation/screens/pos_screen.dart';
import 'package:inventori/presentation/screens/receiving_session_screen.dart';

part 'router.g.dart';

final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();

@riverpod
GoRouter router(Ref ref) {
  // Watch the Supabase Auth state!
  final authState = ref.watch(authStateProvider);

  return GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: RouteConstants.splash,
    redirect: (BuildContext context, GoRouterState state) async {
      final isGoingToSplash = state.matchedLocation == RouteConstants.splash;
      final isGoingToLogin = state.matchedLocation == RouteConstants.login;
      final isGoingToOnboarding =
          state.matchedLocation == RouteConstants.onboarding;

      if (authState.isLoading) {
        return isGoingToSplash ? null : RouteConstants.splash;
      }

      final isLoggedIn = authState.hasValue && authState.value != null;

      // If not logged in, send to login (or onboarding on very first launch)
      if (!isLoggedIn) {
        if (isGoingToLogin || isGoingToOnboarding) return null;
        final isFirst = await ref.read(firstLaunchProvider.future);
        if (isFirst) return RouteConstants.onboarding;
        return RouteConstants.login;
      }

      // Logged in — mark first launch done, go to dashboard
      if (isLoggedIn && (isGoingToLogin || isGoingToOnboarding || isGoingToSplash)) {
        // Mark first launch complete so we go to login on next cold start
        final prefs = await ref.read(firstLaunchProvider.future);
        if (prefs) {
          final sp = await ref.read(sharedPrefsProvider.future);
          await sp.setBool('is_first_launch', false);
        }
        return RouteConstants.dashboard;
      }

      return null;
    },
    routes: <RouteBase>[
      GoRoute(
        path: RouteConstants.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: RouteConstants.onboarding,
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: RouteConstants.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteConstants.dashboard,
        builder: (context, state) => const DashboardScreen(),
      ),
      GoRoute(
        path: RouteConstants.pos,
        builder: (context, state) => const PosScreen(),
      ),
      GoRoute(
        path: '/receiving-session',
        name: 'receiving-session',
        builder: (context, state) => const ReceivingSessionScreen(),
      ),
    ],
  );
}
