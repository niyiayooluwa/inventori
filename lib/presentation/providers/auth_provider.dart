/// {@template auth_provider_file}
/// Manages the authentication state and session lifecycle of the user.
///
/// Layer: **Presentation (State Management)** — This file bridges the domain 
/// entities (like [UserModel]) with the UI via Riverpod providers.
///
/// Responsibilities:
///   - Expose the current user session to the app.
///   - Determine if the app is loading its initial session state.
///   - Determine if this is the first launch (for onboarding).
///
/// Relationships:
///   - Consumed heavily by the `routerProvider` to restrict access to protected screens.
/// {@endtemplate}

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// {@template auth_state_class}
/// Represents the authentication state of the user.
///
/// Pattern: Immutable Data Class / State Object.
///
/// This holds both the user payload and the loading status so the UI knows
/// exactly what phase of authentication the app is currently in.
/// {@endtemplate}
class AuthState {
  /// The authenticated user. 
  /// 
  /// Returns null if no user is logged in or if the session expired.
  final UserModel? user;

  /// Indicates whether the authentication state is currently loading from disk/network.
  /// 
  /// Defaults to true on startup to prevent the router from prematurely redirecting.
  final bool isLoading;

  /// Creates a new [AuthState] with the given [user] and [isLoading] status.
  ///
  /// [user] - The logged-in user, or null.
  /// [isLoading] - True if resolving the initial session.
  AuthState({this.user, this.isLoading = true});

  /// Creates a copy of this [AuthState] but with the given fields replaced with the new values.
  ///
  /// Useful for state updates in immutable architectures.
  ///
  /// Returns: A new [AuthState] instance.
  AuthState copyWith({UserModel? user, bool? isLoading}) {
    return AuthState(
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// {@template auth_notifier_class}
/// Manages the authentication state of the application.
///
/// Pattern: StateNotifier.
///
/// Responsibilities:
///   - Resolve the initial authentication state from local storage.
///   - Expose synchronous methods to log in or log out.
///   - Automatically trigger rebuilds for any widgets watching [authProvider].
/// {@endtemplate}
class AuthNotifier extends StateNotifier<AuthState> {
  /// Initializes the notifier and immediately kicks off the async session check.
  AuthNotifier() : super(AuthState()) {
    _checkInitialAuth();
  }

  /// Evaluates local storage to see if the user has an active session or 
  /// if this is the first launch.
  ///
  /// Returns: A [Future] representing the completion of the check.
  /// 
  /// NOTE: Even if a session exists, this app might require a PIN login on launch 
  /// for security. Hence, the `user` is often left null here.
  Future<void> _checkInitialAuth() async {
    final prefs = await SharedPreferences.getInstance();
    // Default to true if the key doesn't exist.
    final isFirstLaunch = prefs.getBool('is_first_launch') ?? true;
    
    if (isFirstLaunch) {
      // Done loading, but no user is set. Router handles sending to Onboarding.
      state = state.copyWith(isLoading: false);
      return;
    }
    
    // Check if there's a saved session or just require login every time
    // For this app, typically require PIN on launch for security
    state = state.copyWith(isLoading: false);
  }

  /// Logs the user in by updating the state with the provided [user] and sets loading to false.
  ///
  /// [user] - The authenticated domain model representing the current user.
  /// 
  /// Returns: void. Side-effects: UI rebuilds, Router may redirect.
  void login(UserModel user) {
    state = state.copyWith(user: user, isLoading: false);
  }

  /// Logs the user out by clearing the user from the state and setting loading to false.
  ///
  /// Returns: void. Side-effects: UI rebuilds, Router redirects to Login.
  void logout() {
    state = AuthState(isLoading: false);
  }
}

/// {@template auth_provider}
/// A provider that exposes the [AuthNotifier] state.
///
/// State Managed: [AuthState].
/// Who should use it: Routers, Navigation Guards, and Profile/Settings widgets.
/// Dependencies: None directly.
/// Auto-dispose: False. Keeps the auth state alive for the entire app lifecycle.
/// {@endtemplate}
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});

/// {@template first_launch_provider}
/// A provider that checks if it's the very first launch of the app.
///
/// State Managed: A boolean future resolving to true if first launch.
/// Who should use it: The AppRouter for determining if the onboarding screen is needed.
/// Auto-dispose: False.
/// {@endtemplate}
final firstLaunchProvider = FutureProvider<bool>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool('is_first_launch') ?? true;
});
