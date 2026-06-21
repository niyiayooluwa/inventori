import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/app_providers.dart';

class OnboardingScreen extends HookConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Hooks replace the StatefulWidget boilerplate perfectly
    final nameController = useTextEditingController();
    final pinController = useTextEditingController();
    final confirmPinController = useTextEditingController();
    
    // UI State management
    final recoveryCode = useState<String?>(null);
    final isLoading = useState<bool>(false);
    
    // Access the Shadcn theme dynamically instead of hardcoding colors
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    Future<void> submit() async {
      final name = nameController.text.trim();
      final pin = pinController.text;
      final confirmPin = confirmPinController.text;

      // Client-side validation
      if (name.isEmpty || pin.length < 4) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text('Please enter a valid name and a 4-digit PIN.'),
          ),
        );
        return;
      }

      if (pin != confirmPin) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text('PINs do not match.'),
          ),
        );
        return;
      }

      isLoading.value = true;
      try {
        final authUseCases = ref.read(authUseCasesProvider);
        
        // This generates the account and returns the plaintext recovery code
        final code = await authUseCases.setupOwnerAccount(name, pin);
        
        // Triggers the UI to switch to the success screen
        recoveryCode.value = code;
      } catch (e) {
        ShadToaster.of(context).show(
          ShadToast.destructive(description: Text('Setup failed: $e')),
        );
      } finally {
        isLoading.value = false;
      }
    }

    // If the account was created successfully, show the Recovery Code view
    if (recoveryCode.value != null) {
      return Scaffold(
        backgroundColor: colorScheme.background,
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: ShadCard(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: Colors.amber.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.vpn_key_rounded, color: Colors.amber, size: 32),
                  ),
                  const SizedBox(height: 24),
                  Text('Save Your Recovery Code', style: textTheme.h3),
                  const SizedBox(height: 8),
                  Text(
                    'This is the ONLY way to recover your account if you forget your PIN. Write it down securely.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: colorScheme.mutedForeground, height: 1.5),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: colorScheme.muted,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: colorScheme.border),
                    ),
                    child: Text(
                      recoveryCode.value!,
                      style: TextStyle(
                        fontSize: 32,
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        letterSpacing: 4.0,
                        color: colorScheme.foreground,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  ShadButton(
                    width: double.infinity,
                    onPressed: () => context.go(RouteConstants.login),
                    child: const Text('I have saved it securely'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    // Default state: The Onboarding Form
    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 48.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Muted Store Icon Container
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colorScheme.muted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(Icons.storefront_rounded, size: 28, color: colorScheme.foreground),
              ),
              const SizedBox(height: 24),
              Text('Welcome to Inventori', style: textTheme.h3),
              const SizedBox(height: 8),
              Text(
                'Let\'s set up your owner account. This will be the primary administrator account.',
                style: TextStyle(color: colorScheme.mutedForeground, height: 1.5),
              ),
              const SizedBox(height: 40),

              Text('Full Name', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colorScheme.foreground)),
              const SizedBox(height: 8),
              ShadInput(
                controller: nameController,
                placeholder: const Text('e.g. Victor Owner'),
              ),
              const SizedBox(height: 24),
              
              Text('Create 4-Digit PIN', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colorScheme.foreground)),
              const SizedBox(height: 8),
              ShadInput(
                controller: pinController,
                placeholder: const Text('••••'),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
              ),
              const SizedBox(height: 24),

              Text('Confirm PIN', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: colorScheme.foreground)),
              const SizedBox(height: 8),
              ShadInput(
                controller: confirmPinController,
                placeholder: const Text('••••'),
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8),
              ),
              const SizedBox(height: 48),

              ShadButton(
                width: double.infinity,
                onPressed: isLoading.value ? null : submit,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (isLoading.value)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: SizedBox(
                          width: 16, 
                          height: 16, 
                          child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.background)
                        ),
                      ),
                    Text(isLoading.value ? 'Creating...' : 'Create Account'),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
