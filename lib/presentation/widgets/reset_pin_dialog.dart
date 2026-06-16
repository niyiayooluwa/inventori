/// {@template reset_pin_dialog_file}
/// Provides a dialog widget to reset a user's PIN using a recovery code.
///
/// Layer: **Presentation**
///
/// This file defines the [ResetPinDialog], which handles the UI for resetting
/// a forgotten PIN. It fetches the list of active users, allows selection,
/// and delegates the reset logic to the authentication usecases.
///
/// Responsibilities:
///   - Fetch and display a dropdown of active users.
///   - Capture a recovery code and a new PIN.
///   - Validate the input fields client-side.
///   - Call `authUseCasesProvider` to perform the actual reset operation.
///
/// Relationships:
///   - Reads [userRepositoryProvider] to fetch users.
///   - Reads [authUseCasesProvider] to execute the domain logic.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/user_model.dart';

/// {@template reset_pin_dialog}
/// A dialog widget that allows resetting a user's PIN.
///
/// Pattern: **ConsumerStatefulWidget**
///
/// This widget needs to be stateful to manage text controllers, the selected
/// user state, and the asynchronous loading of the user list. It extends
/// [ConsumerStatefulWidget] to interact with Riverpod providers.
///
/// What it manages:
///   - Text controllers for the recovery code and new PIN.
///   - The locally fetched list of active [UserModel]s.
///   - The currently selected [UserModel].
///
/// What it does NOT do:
///   - It does not generate or send the recovery code itself.
///   - It does not store the new PIN locally (the usecase/backend handles hashing/storage).
///
/// Gotchas:
///   - The dialog assumes `authUseCasesProvider`'s `resetPinWithRecoveryCode`
///     returns a boolean indicating success. If the backend changes this to throw,
///     this UI will need updated error handling.
/// {@endtemplate}
class ResetPinDialog extends ConsumerStatefulWidget {
  /// Creates a [ResetPinDialog].
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  const ResetPinDialog({super.key});

  @override
  ConsumerState<ResetPinDialog> createState() => _ResetPinDialogState();
}

class _ResetPinDialogState extends ConsumerState<ResetPinDialog> {
  /// The currently selected user from the dropdown. Null if no users are loaded yet.
  UserModel? _selectedUser;
  
  /// Controller for the admin-provided or email-provided recovery code.
  final _recoveryCodeController = TextEditingController();
  
  /// Controller for the desired new PIN.
  final _newPinController = TextEditingController();
  
  /// Locally cached list of active users fetched from the repository.
  List<UserModel> _users = [];

  /// Initializes the dialog and kicks off the user fetching process.
  ///
  /// Returns: void.
  ///
  /// Throws: Nothing.
  @override
  void initState() {
    super.initState();
    // Start fetching users immediately when the dialog mounts.
    _loadUsers();
  }

  /// Cleans up resources when the dialog is dismissed.
  ///
  /// NOTE: Text controllers must be disposed to prevent memory leaks.
  @override
  void dispose() {
    _recoveryCodeController.dispose();
    _newPinController.dispose();
    super.dispose();
  }

  /// Fetches active users from the repository and populates the dropdown.
  ///
  /// Updates local state with the user list and defaults the selection
  /// to the first user if the list is not empty.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: Might throw if [userRepositoryProvider] fails. Errors are currently unhandled.
  void _loadUsers() async {
    // Fetch only active users so we don't try to reset PINs for disabled accounts.
    final users = await ref.read(userRepositoryProvider).getActiveUsers();
    
    // Safety check in case the widget was unmounted during the async gap.
    if (!mounted) return;

    setState(() {
      _users = users;
      // Automatically select the first user to save a tap, if possible.
      if (users.isNotEmpty) _selectedUser = users.first;
    });
  }

  /// Validates input and attempts to reset the PIN via the domain layer.
  ///
  /// Checks if a user is selected, the code is provided, and the PIN meets length
  /// requirements. Then calls the auth usecase. Displays a toast based on success.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: Handled safely by expecting `resetPinWithRecoveryCode` to return false on failure.
  void _submit() async {
    // If somehow the user list is empty or none is selected, do nothing.
    if (_selectedUser == null) return;
    
    final code = _recoveryCodeController.text;
    final newPin = _newPinController.text;

    // Client-side guard: basic validation to save a network/DB roundtrip.
    if (code.isEmpty || newPin.length < 4) {
      ShadToaster.of(context).show(
        const ShadToast.destructive(description: Text('Invalid recovery code or PIN too short.')),
      );
      return;
    }

    // Delegate to the domain layer usecase.
    final success = await ref.read(authUseCasesProvider).resetPinWithRecoveryCode(_selectedUser!.id!, code, newPin);

    // Guard against unmounted state before showing UI feedback.
    if (mounted) {
      if (success) {
        ShadToaster.of(context).show(const ShadToast(description: Text('PIN reset successfully!')));
        // Pop true to indicate a successful reset to the caller.
        Navigator.of(context).pop(true);
      } else {
        // A generic error message. If the code is wrong, the usecase returns false.
        ShadToaster.of(context).show(const ShadToast.destructive(description: Text('Invalid Recovery Code.')));
      }
    }
  }

  /// Builds the dialog interface.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: An [AlertDialog] containing the reset PIN form.
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reset PIN'),
      content: Column(
        // min ensures the dialog shrinks to fit its content rather than filling the screen.
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Only show the dropdown if we have loaded users to prevent errors.
          if (_users.isNotEmpty)
            ShadSelect<UserModel>(
              initialValue: _selectedUser,
              placeholder: const Text('Select User'),
              options: _users.map((u) => ShadOption(value: u, child: Text(u.name))).toList(),
              // Update the local state when the user selects a different account.
              onChanged: (u) => setState(() => _selectedUser = u),
              selectedOptionBuilder: (context, u) => Text(u.name),
            ),
          const SizedBox(height: 16),
          ShadInput(controller: _recoveryCodeController, placeholder: const Text('Recovery Code')),
          const SizedBox(height: 8),
          // obscureText is used so the new PIN isn't visible over the admin's shoulder.
          ShadInput(controller: _newPinController, placeholder: const Text('New 4-Digit PIN'), obscureText: true, keyboardType: TextInputType.number),
        ],
      ),
      actions: [
        // Pop false to indicate cancellation.
        ShadButton.outline(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
        ShadButton(onPressed: _submit, child: const Text('Reset PIN')),
      ],
    );
  }
}
