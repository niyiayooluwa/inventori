/// {@template login_screen}
/// The login screen where users authenticate with their PIN.
///
/// Layer: **Presentation**
///
/// This screen displays a list of active users, allows selection via dropdown,
/// and captures PIN entry using a custom numeric keypad. It delegates
/// authentication to [authUseCasesProvider] and updates the global auth state
/// via [authProvider] on success.
///
/// Uses hooks for local state management.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/app_providers.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';
import 'package:inventori/data/models/user_model.dart';
import 'package:inventori/presentation/widgets/numeric_keypad.dart';

/// The login screen widget.
///
/// Uses hooks to manage local state for user selection and PIN entry.
class LoginScreen extends HookConsumerWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // --- Local State using hooks ---
    final selectedUser = useState<UserModel?>(null);
    final pin = useState<String>('');
    final users = useState<List<UserModel>>([]);
    final isLoading = useState<bool>(true);

    // --- Side effect: Load users on mount ---
    useEffect(() {
      final future = ref.read(userRepositoryProvider).getActiveUsers();
      future.then((result) {
        if (users.value.isEmpty) {
          users.value = result;
          if (result.isNotEmpty) selectedUser.value = result.first;
        }
        isLoading.value = false;
      });
      return null; // No cleanup needed
    }, const []);

    // --- Helpers ---
    const maxPinLength = 6;

    void onKeyPressed(String key) {
      if (pin.value.length < maxPinLength) {
        pin.value = pin.value + key;
      }
    }

    void onBackspace() {
      if (pin.value.isNotEmpty) {
        pin.value = pin.value.substring(0, pin.value.length - 1);
      }
    }

    Future<void> submit() async {
      if (selectedUser.value == null || pin.value.isEmpty) return;

      final authUseCases = ref.read(authUseCasesProvider);
      final user = await authUseCases.login(selectedUser.value!.id!, pin.value);

      if (user != null) {
        ref.read(authProvider.notifier).login(user);
      } else {
        pin.value = '';
        if (context.mounted) {
          ShadToaster.of(context).show(
            const ShadToast.destructive(
              title: Text('Error'),
              description: Text('Incorrect PIN. Please try again.'),
            ),
          );
        }
      }
    }

    // --- Build ---
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // App Logo / Icon
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: ShadTheme.of(context).colorScheme.primary,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    size: 36,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 16),

                // App Name
                Text(
                  'Inventori',
                  style: ShadTheme.of(
                    context,
                  ).textTheme.h4.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),

                // Subtitle
                Text(
                  'Enter your PIN to access your store.',
                  style: ShadTheme.of(context).textTheme.p.copyWith(
                    color: ShadTheme.of(context).colorScheme.mutedForeground,
                  ),
                ),
                const SizedBox(height: 40),

                // User Selector Dropdown
                if (isLoading.value)
                  const SpinKitRipple(color: Colors.white, size: 30)
                else if (users.value.isEmpty)
                  Text(
                    'No users found. Please contact the store owner.',
                    style: ShadTheme.of(context).textTheme.p.copyWith(
                      color: ShadTheme.of(context).colorScheme.mutedForeground,
                    ),
                  )
                else
                  ShadSelect<UserModel>(
                    initialValue: selectedUser.value,
                    placeholder: const Text('Select User'),
                    options: users.value
                        .map(
                          (user) =>
                              ShadOption(value: user, child: Text(user.name)),
                        )
                        .toList(),
                    onChanged: (user) {
                      selectedUser.value = user;
                      pin.value = ''; // Clear PIN when user changes
                    },
                    selectedOptionBuilder: (context, user) => Text(user.name),
                  ),

                const SizedBox(height: 32),

                // PIN Dots
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(maxPinLength, (index) {
                    final isFilled = index < pin.value.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled
                            ? ShadTheme.of(context).colorScheme.primary
                            : ShadTheme.of(context).colorScheme.muted,
                        border: Border.all(
                          color: isFilled
                              ? ShadTheme.of(context).colorScheme.primary
                              : ShadTheme.of(context).colorScheme.muted,
                          width: 2,
                        ),
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 40),

                // Numeric Keypad
                NumericKeypad(
                  onKeyPressed: onKeyPressed,
                  onBackspace: onBackspace,
                  onSubmit: submit,
                ),

                const SizedBox(height: 24),

                // Help text
                Text(
                  'Forgot your PIN? Contact the store owner.',
                  style: ShadTheme.of(context).textTheme.small.copyWith(
                    color: ShadTheme.of(context).colorScheme.mutedForeground,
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
