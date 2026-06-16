/// {@template main_file}
/// The main entry point of the application.
///
/// Layer: **Root** — This file wires up the Flutter engine, dependency injection,
/// background services, and the root widget.
///
/// Responsibilities:
///   - Initialize Flutter bindings.
///   - Initialize and schedule background tasks.
///   - Construct the Riverpod ProviderContainer.
///   - Mount the root [MainApp] widget.
/// {@endtemplate}
library;

import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/router/router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

import 'package:inventori/core/utils/background_tasks.dart';

/// The main entry point of the application.
///
/// Asynchronous execution allows for critical pre-flight checks and service
/// initializations before the first frame is rendered.
///
/// Returns: A [Future] representing the completion of app startup.
///
/// NOTE: Any heavy synchronous work here will delay the splash screen rendering.
Future<void> main() async {
  // Ensure the Flutter framework is fully attached to the host platform.
  // This is required because we are calling async native code (Workmanager) before runApp.
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize the Workmanager plugin for background isolate execution.
  await BackgroundTaskManager.initialize();
  // Register the daily expiry and report jobs with the OS scheduler.
  BackgroundTaskManager.registerPeriodicTasks();
  // Run critical fallbacks immediately on startup in case the OS killed the background tasks.
  await BackgroundTaskManager.runStartupFallbacks();

  // Create a dedicated container for Riverpod to hold app-wide state.
  // Passing this explicitly to UncontrolledProviderScope is useful for tests or external access.
  final container = ProviderContainer();

  // Mount the root widget tree.
  runApp(
    UncontrolledProviderScope(container: container, child: const MainApp()),
  );
}

/// {@template main_app_widget}
/// The root widget of the application.
///
/// Layer: **Presentation** — This widget defines the global theme and routing.
///
/// Pattern: ConsumerWidget
///
/// Responsibilities:
///   - Provide the [ShadApp] styling context.
///   - Hook up the GoRouter configuration to the app.
/// {@endtemplate}
class MainApp extends ConsumerWidget {
  /// Creates the [MainApp] widget.
  const MainApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Watch the GoRouter provider to react to authentication state changes automatically.
    final router = ref.watch(routerProvider);

    return ShadApp.router(
      title: 'Inventori',
      // Apply the Shadcn UI theme using a violet color scheme.
      theme: ShadThemeData(
        colorScheme: const ShadZincColorScheme.light(),
        radius: BorderRadius.circular(8),
      ),
      routerConfig: router,
    );
  }
}
