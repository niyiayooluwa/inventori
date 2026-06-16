/// {@template onboarding_screen}
/// The onboarding screen for setting up the initial store owner account.
///
/// Layer: **Presentation**
///
/// This screen is displayed when the app is launched for the very first time
/// (no users exist in the database). It captures the owner's name and PIN,
/// creates the account via [authUseCasesProvider], and displays the generated
/// recovery code before navigating to the login screen.
///
/// Uses hooks for form state management.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/core/constants/route_constants.dart';

/// The onboarding screen widget.
///
/// Uses hooks to manage form controllers and the recovery code state.
class OnboardingScreen extends HookConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- Hooks for form controllers ---
    final nameController = useTextEditingController();
    final pinController = useTextEditingController();

    // --- Hook for recovery code state ---
    final recoveryCode = useState<String?>(null);

    // --- Helpers ---
    const minPinLength = 4;

    Future<void> submit() async {
      final name = nameController.text.trim();
      final pin = pinController.text;

      // Client-side validation
      if (name.isEmpty || pin.length < minPinLength) {
        if (context.mounted) {
          ShadToaster.of(context).show(
            const ShadToast.destructive(
              title: Text('Validation Error'),
              description: Text(
                'Please enter a valid name and a PIN of at least 4 digits.',
              ),
            ),
          );
        }
        return;
      }

      final authUseCases = ref.read(authUseCasesProvider);
      final code = await authUseCases.setupOwnerAccount(name, pin);

      if (!context.mounted) return;

      // Success — show the recovery code
      recoveryCode.value = code;
    }

    // --- Build ---
    // If setup is complete, show the recovery code.
    if (recoveryCode.value != null) {
      return _buildRecoveryCodeView(context, recoveryCode.value!);
    }

    // Otherwise, show the registration form.
    return _buildRegistrationForm(
      context,
      nameController,
      pinController,
      submit,
    );
  }

  /// Builds the registration form view.
  Widget _buildRegistrationForm(
    BuildContext context,
    TextEditingController nameController,
    TextEditingController pinController,
    VoidCallback onSubmit,
  ) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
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

                  // Name Input
                  ShadInput(
                    controller: nameController,
                    placeholder: const Text('Your Name'),
                    leading: const Icon(Icons.person_outline_rounded, size: 18),
                  ),
                  const SizedBox(height: 16),

                  // PIN Input
                  ShadInput(
                    controller: pinController,
                    placeholder: const Text('Create a 4-6 digit PIN'),
                    leading: const Icon(Icons.lock_outline_rounded, size: 18),
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                  ),
                  const SizedBox(height: 8),

                  // Hint text
                  Text(
                    'Choose a PIN you will remember. This will be used to log in.',
                    style: ShadTheme.of(context).textTheme.small.copyWith(
                      color: ShadTheme.of(context).colorScheme.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 32),

                  // Submit Button
                  ShadButton(
                    onPressed: onSubmit,
                    width: double.infinity,
                    child: const Text('Create Account'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the recovery code display view.
  ///
  /// Shows the generated recovery code prominently with a warning to save it.
  Widget _buildRecoveryCodeView(BuildContext context, String code) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ShadCard(
              title: const Text('Setup Complete! 🎉'),
              description: const Text(
                'Save this recovery code. It is the only way to recover your account if you forget your PIN.',
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 24),

                  // Recovery Code
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: ShadTheme.of(context).colorScheme.muted,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: ShadTheme.of(context).colorScheme.border,
                      ),
                    ),
                    child: Text(
                      code,
                      style: ShadTheme.of(context).textTheme.h2.copyWith(
                        fontWeight: FontWeight.bold,
                        letterSpacing: 6,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Warning
                  Row(
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: ShadTheme.of(context).colorScheme.destructive,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Write this down and keep it safe. You will not see it again.',
                          style: ShadTheme.of(context).textTheme.small.copyWith(
                            color: ShadTheme.of(
                              context,
                            ).colorScheme.destructive,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),

                  // Proceed to Login Button
                  ShadButton(
                    onPressed: () => context.go(RouteConstants.login),
                    width: double.infinity,
                    child: const Text('Proceed to Login'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
