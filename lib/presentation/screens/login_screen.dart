/// {@template login_screen_file}
/// Provides the login screen where users authenticate to access the app.
///
/// Layer: **Presentation**
///
/// This file contains the [LoginScreen] widget. It fetches a list of active
/// users, allows the user to select their profile from a dropdown, and
/// captures their PIN using a custom [NumericKeypad].
///
/// Responsibilities:
///   - Load and display available (active) users.
///   - Capture PIN input visually via secure dots.
///   - Delegate authentication to `authUseCasesProvider`.
///   - Update global auth state via `authProvider` upon successful login.
///
/// Relationships:
///   - Uses [NumericKeypad] for PIN entry.
///   - Reads [userRepositoryProvider] to fetch the user list.
///   - Reads [authUseCasesProvider] to verify credentials.
///   - Mutates [authProvider] to trigger router redirects on success.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:inventori/presentation/widgets/numeric_keypad.dart';

/// {@template login_screen}
/// A screen widget that handles user login.
///
/// Pattern: **ConsumerStatefulWidget**
///
/// This screen manages local state for the user selection and the currently
/// entered PIN string. It extends [ConsumerStatefulWidget] to interact with
/// Riverpod for data fetching and authentication logic.
///
/// What it manages:
///   - Local string state for the typed PIN.
///   - Local list of active [UserModel]s.
///   - The currently selected [UserModel].
///
/// What it does NOT do:
///   - It does not directly navigate to the dashboard. Instead, it updates
///     the global `authProvider`, and the GoRouter's global redirect logic
///     detects the auth state change and performs the navigation automatically.
///
/// Gotchas:
///   - The PIN visually limits to 4 dots, but the underlying string allows up
///     to 8 characters to support longer PINs if configured. However, the visual
///     dots will not exceed 4 in the UI.
/// {@endtemplate}
class LoginScreen extends ConsumerStatefulWidget {
  /// Creates a [LoginScreen].
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  /// The currently selected user from the dropdown.
  UserModel? _selectedUser;
  
  /// The current PIN entered by the user, stored as a plain string.
  String _pin = '';
  
  /// The list of active users loaded from the database.
  List<UserModel> _users = [];

  /// Initializes the screen and fetches the user list.
  ///
  /// Returns: void.
  ///
  /// Throws: Nothing.
  @override
  void initState() {
    super.initState();
    // Fetch available users as soon as the screen mounts.
    _loadUsers();
  }

  /// Fetches active users and populates the dropdown.
  ///
  /// Updates the local `_users` list. If the list is not empty, defaults
  /// `_selectedUser` to the first user.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: May throw if the repository call fails (unhandled).
  void _loadUsers() async {
    final users = await ref.read(userRepositoryProvider).getActiveUsers();
    
    // Safety check in case the widget unmounted during the async fetch.
    if (!mounted) return;

    setState(() {
      _users = users;
      // Pre-select the first user for convenience.
      if (users.isNotEmpty) _selectedUser = users.first;
    });
  }

  /// Handles numeric key presses from the custom keypad.
  ///
  /// Appends the pressed [key] to the current `_pin` string, up to a maximum
  /// of 8 characters.
  ///
  /// Parameters:
  ///   [key] - The string representation of the tapped digit (e.g., '1').
  ///
  /// Returns: void.
  ///
  /// NOTE: Max length is hardcoded to 8 here, even though standard PINs are 4.
  void _onKeyPressed(String key) {
    // Prevent the PIN from growing unbounded.
    if (_pin.length < 8) {
      setState(() => _pin += key);
    }
  }

  /// Handles the backspace key press from the custom keypad.
  ///
  /// Removes the last character from the `_pin` string if it is not empty.
  ///
  /// Returns: void.
  void _onBackspace() {
    if (_pin.isNotEmpty) {
      setState(() => _pin = _pin.substring(0, _pin.length - 1));
    }
  }

  /// Submits the selected user and entered PIN for authentication.
  ///
  /// Verifies credentials against the domain usecase. On success, updates
  /// the global auth state. On failure, clears the PIN and shows an error.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: Nothing directly; errors are caught/handled by the usecase
  ///         returning null.
  void _submit() async {
    // Prevent submission if the form is incomplete.
    if (_selectedUser == null || _pin.isEmpty) return;

    final authUseCases = ref.read(authUseCasesProvider);
    
    // Attempt to authenticate against the database.
    final user = await authUseCases.login(_selectedUser!.id!, _pin);

    if (user != null) {
      // Success! Update the global auth provider.
      // NOTE: Navigation is handled automatically by GoRouter's redirect
      //       listening to authProvider changes. We do not call context.go() here.
      ref.read(authProvider.notifier).login(user);
    } else {
      // Failure! Clear the PIN so the user can try again immediately.
      setState(() => _pin = '');
      
      if (mounted) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            title: Text('Error'),
            description: Text('Incorrect PIN'),
          ),
        );
      }
    }
  }

  /// Builds the login screen UI.
  ///
  /// Displays the app logo, user selection dropdown, secure PIN indicator dots,
  /// and the custom numeric keypad.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: A [Scaffold].
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          // SingleChildScrollView prevents overflow when the screen is small.
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.storefront,
                  size: 80,
                  color: Colors.deepPurple,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Inventori',
                  style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 40),

                // Show a loader until the user list is populated.
                if (_users.isEmpty)
                  const CircularProgressIndicator()
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: ShadSelect<UserModel>(
                      initialValue: _selectedUser,
                      placeholder: const Text('Select User'),
                      options: _users
                          .map(
                            (user) =>
                                ShadOption(value: user, child: Text(user.name)),
                          )
                          .toList(),
                      // When a new user is selected, clear the current PIN.
                      onChanged: (user) => setState(() {
                        _selectedUser = user;
                        _pin = '';
                      }),
                      selectedOptionBuilder: (context, user) => Text(user.name),
                    ),
                  ),

                const SizedBox(height: 30),

                // PIN Dots: Visually indicate how many digits have been typed.
                // NOTE: This always renders 4 dots, regardless of _pin.length allowed above.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        // Color the dot deeply if the user has typed a digit for this position.
                        color: index < _pin.length
                            ? Colors.deepPurple
                            : Colors.grey.shade300,
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 40),

                // Render the custom keypad and bind its callbacks.
                NumericKeypad(
                  onKeyPressed: _onKeyPressed,
                  onBackspace: _onBackspace,
                  onSubmit: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
