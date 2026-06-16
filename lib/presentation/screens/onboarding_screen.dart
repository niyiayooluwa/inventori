/// {@template onboarding_screen_file}
/// Provides the onboarding screen for setting up the initial store owner account.
///
/// Layer: **Presentation**
///
/// This file defines the [OnboardingScreen], which is displayed when the app
/// is launched for the very first time (i.e., when no users exist in the database).
/// It handles capturing the owner's credentials, creating the account via
/// the domain layer, and prominently displaying the generated recovery code
/// before allowing the user to proceed to the login screen.
///
/// Responsibilities:
///   - Capture and validate the initial owner's name and PIN.
///   - Call `authUseCasesProvider.setupOwnerAccount` to bootstrap the app.
///   - Display the master recovery code to the user.
///   - Navigate to the login screen upon completion.
///
/// Relationships:
///   - Uses [authUseCasesProvider] to execute domain logic.
///   - Navigates via [GoRouter] using [RouteConstants.login].
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/core/constants/route_constants.dart';
import 'package:go_router/go_router.dart';

/// {@template onboarding_screen}
/// A screen widget for onboarding the initial store owner.
///
/// Pattern: **ConsumerStatefulWidget**
///
/// This screen is stateful to manage the form inputs (TextEditingControllers)
/// and to track the local transition between the "form view" and the "success view"
/// where the recovery code is displayed.
///
/// What it manages:
///   - Form input state for the owner's name and initial PIN.
///   - The submission flow and basic client-side validation.
///   - UI state representing the generated recovery code.
///
/// What it does NOT do:
///   - It does not check if an owner already exists (the routing logic should
///     prevent navigation to this screen if the app is already setup).
///   - It does not automatically log the user in; it navigates to the login screen.
///
/// Gotchas:
///   - The screen completely replaces its content with the recovery code once
///     successful. The user MUST note this code down, as navigating away will
///     lose access to it forever.
/// {@endtemplate}
class OnboardingScreen extends ConsumerStatefulWidget {
  /// Creates an [OnboardingScreen].
  ///
  /// Parameters:
  ///   [key] - Optional widget key.
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  /// Controller for the store owner's name input.
  final _nameController = TextEditingController();
  
  /// Controller for the store owner's initial PIN input.
  final _pinController = TextEditingController();
  
  /// Holds the generated master recovery code.
  /// If null, the screen renders the registration form.
  /// If non-null, the screen renders the success card displaying the code.
  String? _recoveryCode;

  /// Cleans up text controllers when the screen is destroyed.
  ///
  /// NOTE: Disposing controllers prevents memory leaks.
  @override
  void dispose() {
    _nameController.dispose();
    _pinController.dispose();
    super.dispose();
  }

  /// Validates input and delegates the owner account setup to the domain layer.
  ///
  /// On successful setup, it receives a recovery code from the backend/database
  /// and updates the local state to display it.
  ///
  /// Returns: void (Future).
  ///
  /// Throws: May throw if the repository or usecase fails, which is currently unhandled.
  void _submit() async {
    final name = _nameController.text.trim();
    final pin = _pinController.text;

    // Client-side guard: enforce minimal data validity before attempting setup.
    if (name.isEmpty || pin.length < 4) {
      ShadToaster.of(context).show(
        const ShadToast(
          title: Text('Error'),
          description: Text(
            'Please enter a valid name and a PIN of at least 4 digits.',
          ),
        ),
      );
      return;
    }

    final authUseCases = ref.read(authUseCasesProvider);
    
    // Call the domain usecase to bootstrap the app.
    final code = await authUseCases.setupOwnerAccount(name, pin);

    // Safety check against the widget unmounting during the async operation.
    if (!mounted) return;

    // Transition to the success view by setting the recovery code.
    setState(() {
      _recoveryCode = code;
    });
  }

  /// Builds the screen UI.
  ///
  /// Renders the success view if [_recoveryCode] is populated; otherwise,
  /// renders the onboarding registration form.
  ///
  /// Parameters:
  ///   [context] - The build context.
  ///
  /// Returns: A [Scaffold] containing the current view.
  ///
  /// Throws: Nothing.
  @override
  Widget build(BuildContext context) {
    // If setup is complete, show the recovery code prominently.
    if (_recoveryCode != null) {
      return Scaffold(
        body: Center(
          child: ShadCard(
            title: const Text('Setup Complete!'),
            description: const Text(
              'Save this recovery code. It is the only way to recover your account if you forget your PIN.',
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 20),
                // Display the code with wide letter spacing for readability.
                Text(
                  _recoveryCode!,
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 5,
                  ),
                ),
                const SizedBox(height: 40),
                ShadButton(
                  // Navigate to the login screen so the user can sign in with their new PIN.
                  onPressed: () => context.go(RouteConstants.login),
                  child: const Text('Go to Login'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Default state: show the initial registration form.
    return Scaffold(
      body: Center(
        // SingleChildScrollView prevents overflow errors if the keyboard pops up.
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: ShadCard(
            title: const Text('Welcome to Inventori'),
            description: const Text(
              'Create the store owner account to get started.',
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 20),
                ShadInput(
                  controller: _nameController,
                  placeholder: const Text('Your Name (e.g. John Doe)'),
                ),
                const SizedBox(height: 16),
                // obscureText prevents the PIN from being visible on screen.
                ShadInput(
                  controller: _pinController,
                  placeholder: const Text('Create a 4-digit PIN'),
                  keyboardType: TextInputType.number,
                  obscureText: true,
                ),
                const SizedBox(height: 32),
                ShadButton(
                  onPressed: _submit,
                  child: const Text('Create Account'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
