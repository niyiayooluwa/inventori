import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:inventori/core/error/error_handler.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    final emailCtrl = useTextEditingController();
    final passwordCtrl = useTextEditingController();
    final isLoading = useState<bool>(false);

    Future<void> submitLogin() async {
      if (emailCtrl.text.isEmpty || passwordCtrl.text.isEmpty) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(
            description: Text('Enter email and password.'),
          ),
        );
        return;
      }

      isLoading.value = true;
      try {
        await ref
            .read(authRepositoryProvider)
            .signIn(emailCtrl.text.trim(), passwordCtrl.text);
        // Supabase Stream handles redirection automatically in router!
      } catch (e, st) {
        debugPrint('Login Error: $e\n$st');
        if (context.mounted) {
          final friendlyMessage = AppErrorHandler.getUserFriendlyMessage(e);
          ShadToaster.of(
            context,
          ).show(ShadToast.destructive(description: Text(friendlyMessage)));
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
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: colorScheme.foreground,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: colorScheme.foreground.withValues(alpha: 0.2),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: SvgPicture.asset(
                    'assets/logo.svg',
                    colorFilter: ColorFilter.mode(
                      colorScheme.background,
                      BlendMode.srcIn,
                    ),
                    width: 28,
                    height: 28,
                  ),
                ),
                const SizedBox(height: 24),
                Text('Welcome Back', style: textTheme.h3),
                const SizedBox(height: 8),
                Text(
                  'Sign in to access your cloud POS',
                  style: TextStyle(color: colorScheme.mutedForeground),
                ),
                const SizedBox(height: 48),

                ShadInput(
                  controller: emailCtrl,
                  placeholder: const Text('Email address'),
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
                ShadInput(
                  controller: passwordCtrl,
                  placeholder: const Text('Password'),
                  obscureText: true,
                ),
                const SizedBox(height: 32),

                ShadButton(
                  width: double.infinity,
                  size: ShadButtonSize.lg,
                  onPressed: isLoading.value ? null : submitLogin,
                  child: isLoading.value
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Login to Store'),
                ),
                const SizedBox(height: 24),

                TextButton(
                  onPressed: () {
                    context.go(RouteConstants.onboarding);
                  },
                  child: Text(
                    'Create New Store / Join with Invite Code',
                    style: TextStyle(
                      color: colorScheme.mutedForeground,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
