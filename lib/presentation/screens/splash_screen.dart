/// {@template splash_screen_file}
/// Provides the initial splash screen displayed during app bootstrap.
///
/// Layer: **Presentation**
///
/// This file defines the [SplashScreen], a purely presentational widget
/// that occupies the screen while asynchronous initialization tasks (like
/// checking local storage for an active session or determining if the store
/// owner account has been set up) resolve in the background.
///
/// Responsibilities:
///   - Render a simple, un-intrusive loading UI.
///   - Prevent interaction until routing logic takes over.
///
/// Relationships:
///   - Rendered by [GoRouter] or the root app while awaiting the
///     auth state provider or database initialization.
/// {@endtemplate}
import 'package:flutter/material.dart';

/// {@template splash_screen}
/// A simple splash screen displaying a loading indicator.
///
/// Pattern: **StatelessWidget**
///
/// This is a dumb widget. It manages no state, triggers no side-effects,
/// and reads no providers.
///
/// What it manages:
///   - A centered indeterminate progress indicator.
///
/// What it does NOT do:
///   - It does not contain the initialization logic itself.
///   - It does not dictate navigation away from itself.
///
/// Gotchas:
///   - If the app gets stuck on this screen, it indicates that the routing
///     initialization (e.g., `redirect` in `GoRouter`) is deadlocked or failed
///     silently before emitting a new path.
/// {@endtemplate}
class SplashScreen extends StatelessWidget {
  /// Creates a [SplashScreen].
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  const SplashScreen({super.key});

  /// Builds the splash screen UI.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: A [Scaffold] containing a centered [CircularProgressIndicator].
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    // Scaffold provides the default white background (or dark mode equivalent).
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
