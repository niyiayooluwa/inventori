/// {@template ui_providers}
/// UI state providers for the application.
///
/// These providers manage ephemeral UI state like the selected tab,
/// FAB open/closed state, and toast notifications.
/// {@endtemplate}
import 'package:hooks_riverpod/hooks_riverpod.dart';

/// Available tabs in the dashboard.
enum AppTab {
  overview,
  stock,
  history,
  settings,
}

/// The currently selected tab in the dashboard.
final selectedTabProvider = StateProvider<AppTab>((ref) => AppTab.overview);

/// Whether the FAB menu is open or closed.
final isFabOpenProvider = StateProvider<bool>((ref) => false);

/// Type of toast to display.
enum ToastType { success, error, loading }

/// The current toast message.
final toastMessageProvider = StateProvider<String?>((ref) => null);

/// The type of the current toast.
final toastTypeProvider = StateProvider<ToastType>((ref) => ToastType.success);
