import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

class OnboardingScreen extends HookConsumerWidget {
  const OnboardingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwner = useState(true);

    final emailController = useTextEditingController();
    final passwordController = useTextEditingController();

    // For Owner
    final storeNameController = useTextEditingController();

    // For Staff
    final inviteCodeController = useTextEditingController();

    final isLoading = useState<bool>(false);

    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    Future<void> submit() async {
      final email = emailController.text.trim();
      final password = passwordController.text;

      if (email.isEmpty || password.length < 6) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text(
              'Please enter a valid email and 6+ char password.',
            ),
          ),
        );
        return;
      }

      isLoading.value = true;
      try {
        final authRepo = ref.read(authRepositoryProvider);

        if (isOwner.value) {
          if (storeNameController.text.isEmpty) {
            ShadToaster.of(context).show(
              const ShadToast.destructive(
                description: Text('Store Name is required.'),
              ),
            );
            return;
          }
          await authRepo.signUpOwner(
            email: email,
            password: password,
            storeName: storeNameController.text.trim(),
          );
        } else {
          if (inviteCodeController.text.isEmpty) {
            ShadToaster.of(context).show(
              const ShadToast.destructive(
                description: Text('Invite Code is required.'),
              ),
            );
            return;
          }
          await authRepo.signUpStaff(
            email: email,
            password: password,
            inviteCode: inviteCodeController.text.trim(),
          );
        }

        // Let the Router handle redirect automatically when AuthState updates
        if (context.mounted) {
          ShadToaster.of(context).show(
            const ShadToast(description: Text('Account Created Successfully!')),
          );
        }
      } catch (e, st) {
        debugPrint('Signup Error: $e\n$st');
        if (context.mounted) {
          final errorMsg = e.toString();
          final shortMsg = errorMsg.length > 100
              ? '${errorMsg.substring(0, 100)}...'
              : errorMsg;
          ShadToaster.of(context).show(
            ShadToast.destructive(
              title: const Text('Setup Failed'),
              description: Text(shortMsg),
            ),
          );
        }
      } finally {
        if (context.mounted) {
          isLoading.value = false;
        }
      }
    }

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32.0, vertical: 48.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: colorScheme.muted,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  Icons.storefront_rounded,
                  size: 28,
                  color: colorScheme.foreground,
                ),
              ),
              const SizedBox(height: 24),
              Text('Welcome to Inventori', style: textTheme.h3),
              const SizedBox(height: 8),
              Text(
                'Let\'s set up your cloud account.',
                style: TextStyle(
                  color: colorScheme.mutedForeground,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 32),

              Row(
                children: [
                  Expanded(
                    child: isOwner.value
                        ? ShadButton(
                            onPressed: () => isOwner.value = true,
                            child: const Text('Owner'),
                          )
                        : ShadButton.outline(
                            onPressed: () => isOwner.value = true,
                            child: const Text('Owner'),
                          ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: !isOwner.value
                        ? ShadButton(
                            onPressed: () => isOwner.value = false,
                            child: const Text('Staff'),
                          )
                        : ShadButton.outline(
                            onPressed: () => isOwner.value = false,
                            child: const Text('Staff'),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 32),

              Text(
                'Email Address',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.foreground,
                ),
              ),
              const SizedBox(height: 8),
              ShadInput(
                controller: emailController,
                placeholder: const Text('store@example.com'),
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 16),

              Text(
                'Create Password',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.foreground,
                ),
              ),
              const SizedBox(height: 8),
              ShadInput(
                controller: passwordController,
                placeholder: const Text('••••••••'),
                obscureText: true,
              ),
              const SizedBox(height: 16),

              if (isOwner.value) ...[
                Text(
                  'Store Name',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.foreground,
                  ),
                ),
                const SizedBox(height: 8),
                ShadInput(
                  controller: storeNameController,
                  placeholder: const Text('e.g. Niyi\'s Supermarket'),
                ),
              ] else ...[
                Text(
                  'Invite Code',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: colorScheme.foreground,
                  ),
                ),
                const SizedBox(height: 8),
                ShadInput(
                  controller: inviteCodeController,
                  placeholder: const Text('e.g. ABCDEF'),
                ),
              ],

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
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: colorScheme.background,
                          ),
                        ),
                      ),
                    Text(isLoading.value ? 'Creating...' : 'Create Account'),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Center(
                child: TextButton(
                  onPressed: () => context.go(RouteConstants.login),
                  child: Text(
                    'Already have an account? Log in',
                    style: TextStyle(
                      color: colorScheme.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
