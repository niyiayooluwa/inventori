/// {@template settings_screen}
/// A screen widget that provides access to application settings.
/// 
/// Layer: **Presentation** — this widget is responsible for presenting admin
/// tools and general settings to the user.
///
/// Responsibilities:
///   - Render a list of administrative actions (e.g., adding an attendant).
///   - Open corresponding dialogs for user management.
///   - Show a placeholder for upcoming features (Cloud Backup).
///
/// What it does NOT do:
///   - It does not contain any business logic for user management.
///   - It does not enforce role guards itself; that is handled by the router
///     or the [DashboardScreen] that links to it.
///
/// Related files:
///   - [AddAttendantDialog]: Dialog for creating new attendant accounts.
///   - [ResetPinDialog]: Dialog for resetting user PINs.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:inventori/presentation/widgets/dialogs/add_attendant_modal.dart';
import 'package:inventori/presentation/widgets/dialogs/reset_pin_modal.dart';

/// A screen widget that provides access to application settings.
/// 
/// This screen allows authorized users to perform administrative tasks
/// such as adding new attendant accounts, resetting user PINs, and
/// viewing upcoming features like cloud synchronization.
class SettingsScreen extends StatelessWidget {
  /// Creates a new [SettingsScreen] widget.
  ///
  /// The [key] parameter is optional and used to control how one widget
  /// replaces another widget in the tree.
  const SettingsScreen({super.key});

  /// Describes the part of the user interface represented by this widget.
  /// 
  /// The [context] argument contains information about the location in the
  /// tree at which this widget is being built.
  /// 
  /// Returns a [Widget] that represents the settings UI layout.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: const Icon(Icons.person_add),
            title: const Text('Add Attendant'),
            subtitle: const Text('Create a new attendant account'),
            onTap: () {
              // Open the dialog to add a new attendant.
              showDialog(
                context: context,
                builder: (context) => const AddAttendantDialog(),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.lock_reset),
            title: const Text('Reset PIN'),
            subtitle: const Text('Change an existing user PIN'),
            onTap: () {
              // Open the dialog to reset an existing user's PIN.
              showDialog(
                context: context,
                builder: (context) => const ResetPinDialog(),
              );
            },
          ),
          ListTile(
            leading: const Icon(Icons.cloud_upload),
            title: const Text('Cloud Backup (Coming Soon)'),
            onTap: () {
              // Placeholder for future feature; show a snackbar instead of navigating.
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Cloud synchronization will be available in V2')),
              );
            },
          ),
        ],
      ),
    );
  }
}

