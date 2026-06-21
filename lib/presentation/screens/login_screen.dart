import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/presentation/widgets/app_dialogs.dart';

class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;

    // --- State Hooks ---
    final pin = useState<String>('');
    final isLoading = useState<bool>(false);
    final selectedUser = useState<UserModel?>(null);

    // Fetch users once when screen loads
    final usersFuture = useMemoized(() => ref.read(userRepositoryProvider).getActiveUsers());
    final usersSnapshot = useFuture(usersFuture);

    // Auto-select the first user if the list loads and nothing is selected yet
    useEffect(() {
      if (usersSnapshot.hasData && usersSnapshot.data!.isNotEmpty && selectedUser.value == null) {
        // Find the owner first, or just pick the first user
        final owner = usersSnapshot.data!.where((u) => u.role == 'owner').firstOrNull;
        selectedUser.value = owner ?? usersSnapshot.data!.first;
      }
      return null;
    }, [usersSnapshot.data]);

    // --- Actions ---
    void onKeypadPress(String value) {
      if (pin.value.length < 4) {
        pin.value += value;
      }
    }

    void onBackspace() {
      if (pin.value.isNotEmpty) {
        pin.value = pin.value.substring(0, pin.value.length - 1);
      }
    }

    void onClear() {
      pin.value = '';
    }

    Future<void> submitLogin() async {
      if (pin.value.length != 4) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(description: Text('Please enter a 4-digit PIN.')),
        );
        return;
      }

      if (selectedUser.value == null) {
        ShadToaster.of(context).show(
          const ShadToast.destructive(description: Text('Please select a user.')),
        );
        return;
      }

      isLoading.value = true;
      try {
        final authUseCases = ref.read(authUseCasesProvider);
        // Uses the atomic login transaction defined in your UI Spec
        final user = await authUseCases.login(selectedUser.value!.id!, pin.value);
        
        if (user == null) {
          throw Exception('Incorrect PIN');
        }

        // Save session to global provider
        ref.read(authProvider.notifier).setUser(user);
        
        // Let GoRouter handle the redirect naturally, or force it:
        if (context.mounted) {
          context.go(RouteConstants.dashboard);
        }
      } catch (e) {
        pin.value = ''; // Clear PIN on failure
        ShadToaster.of(context).show(
          const ShadToast.destructive(description: Text('Incorrect PIN. Please try again.')),
        );
      } finally {
        isLoading.value = false;
      }
    }

    return Scaffold(
      backgroundColor: colorScheme.background,
      body: SafeArea(
        child: usersSnapshot.connectionState == ConnectionState.waiting
            ? const Center(child: CircularProgressIndicator())
            : usersSnapshot.data?.isEmpty ?? true
                ? _buildEmptyState(context, colorScheme)
                : Column(
                    children: [
                      // Header
                      Padding(
                        padding: const EdgeInsets.only(top: 64.0, bottom: 24.0),
                        child: Column(
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                color: colorScheme.foreground,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: colorScheme.foreground.withOpacity(0.2),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Icon(Icons.inventory_2_rounded, color: colorScheme.background, size: 28),
                            ),
                            const SizedBox(height: 16),
                            Text('Welcome Back', style: textTheme.h3),
                            const SizedBox(height: 4),
                            Text('Enter your PIN to access POS', style: TextStyle(color: colorScheme.mutedForeground)),
                          ],
                        ),
                      ),

                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32.0),
                          child: Column(
                            children: [
                              // User Dropdown Selector
                              ShadSelect<UserModel>(
                                placeholder: const Text('Select User'),
                                initialValue: selectedUser.value,
                                onChanged: (val) => selectedUser.value = val,
                                options: usersSnapshot.data!.map((u) {
                                  return ShadOption(
                                    value: u,
                                    child: Text('${u.name} (${u.role.toUpperCase()})'),
                                  );
                                }).toList(),
                                selectedOptionBuilder: (context, value) {
                                  return Text('${value.name} (${value.role.toUpperCase()})', style: const TextStyle(fontWeight: FontWeight.w600));
                                },
                              ),
                              const SizedBox(height: 32),

                              // PIN Dots Indicator
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(4, (index) {
                                  final isFilled = index < pin.value.length;
                                  return Container(
                                    margin: const EdgeInsets.symmetric(horizontal: 8),
                                    width: 14,
                                    height: 14,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isFilled ? colorScheme.foreground : colorScheme.muted,
                                    ),
                                  );
                                }),
                              ),
                              
                              const Spacer(),

                              // Custom Numeric Keypad
                              SizedBox(
                                width: 280,
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _KeypadButton(text: '1', onPressed: () => onKeypadPress('1')),
                                        _KeypadButton(text: '2', onPressed: () => onKeypadPress('2')),
                                        _KeypadButton(text: '3', onPressed: () => onKeypadPress('3')),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _KeypadButton(text: '4', onPressed: () => onKeypadPress('4')),
                                        _KeypadButton(text: '5', onPressed: () => onKeypadPress('5')),
                                        _KeypadButton(text: '6', onPressed: () => onKeypadPress('6')),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _KeypadButton(text: '7', onPressed: () => onKeypadPress('7')),
                                        _KeypadButton(text: '8', onPressed: () => onKeypadPress('8')),
                                        _KeypadButton(text: '9', onPressed: () => onKeypadPress('9')),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        _KeypadButton(
                                          text: 'CLEAR',
                                          isAction: true,
                                          onPressed: onClear,
                                        ),
                                        _KeypadButton(text: '0', onPressed: () => onKeypadPress('0')),
                                        _KeypadButton(
                                          icon: Icons.backspace_outlined,
                                          isAction: true,
                                          onPressed: onBackspace,
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // Submit Button
                              ShadButton(
                                width: double.infinity,
                                size: ShadButtonSize.lg,
                                onPressed: isLoading.value ? null : submitLogin,
                                child: isLoading.value 
                                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Text('Login securely'),
                              ),
                              const SizedBox(height: 16),
                              
                              // Forgot PIN / Recovery
                              TextButton(
                                onPressed: () {
                                  showDialog(
                                    context: context,
                                    builder: (context) => const ResetPinDialog(),
                                  );
                                },
                                child: Text(
                                  'Forgot PIN? Use Recovery Code',
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              
                              // Create New Account / Setup
                              TextButton(
                                onPressed: () {
                                  context.go(RouteConstants.onboarding);
                                },
                                child: Text(
                                  'Create New Setup Account',
                                  style: TextStyle(
                                    color: colorScheme.mutedForeground,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
      ),
    );
  }

  // Shown if somehow a user reaches login but the DB has zero accounts
  Widget _buildEmptyState(BuildContext context, ShadColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.warning_amber_rounded, size: 48, color: colorScheme.mutedForeground),
          const SizedBox(height: 16),
          Text('No Accounts Found', style: ShadTheme.of(context).textTheme.h4),
          const SizedBox(height: 8),
          Text(
            'The system has been wiped or no users exist.',
            style: TextStyle(color: colorScheme.mutedForeground),
          ),
          const SizedBox(height: 24),
          ShadButton(
            child: const Text('Setup App'),
            onPressed: () => context.go(RouteConstants.onboarding),
          ),
        ],
      ),
    );
  }
}

// Custom Keypad Button Widget
class _KeypadButton extends StatelessWidget {
  final String? text;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool isAction;

  const _KeypadButton({
    this.text,
    this.icon,
    required this.onPressed,
    this.isAction = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return SizedBox(
      width: 80,
      height: 64,
      child: isAction
          ? TextButton(
              onPressed: onPressed,
              style: TextButton.styleFrom(
                foregroundColor: colorScheme.mutedForeground,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: icon != null 
                  ? Icon(icon, size: 24)
                  : Text(text!, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.2)),
            )
          : ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.background,
                foregroundColor: colorScheme.foreground,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: colorScheme.border),
                ),
              ),
              child: Text(text!, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w500)),
            ),
    );
  }
}
