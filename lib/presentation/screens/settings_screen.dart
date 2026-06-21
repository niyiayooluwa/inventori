import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:inventori/presentation/widgets/app_dialogs.dart';
import 'package:inventori/router/route_constants.dart';
import 'package:inventori/presentation/providers/auth_provider.dart';

class SettingsScreen extends HookConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = ShadTheme.of(context).colorScheme;
    final textTheme = ShadTheme.of(context).textTheme;
    
    final user = ref.watch(authProvider).user;

    // Helper to get initials
    String getInitials(String name) {
      if (name.isEmpty) return '??';
      final parts = name.trim().split(RegExp(r'\s+'));
      if (parts.length > 1) {
        return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
      }
      return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
    }

    final initials = user != null ? getInitials(user.name) : '??';
    final roleDisplay = user != null 
        ? '${user.role[0].toUpperCase()}${user.role.substring(1).toLowerCase()}' 
        : 'Unknown';

    return Scaffold(
      backgroundColor: Colors.transparent, // Background managed by Dashboard
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Text(
                'Settings',
                style: textTheme.h4.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colorScheme.muted,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colorScheme.background,
                        shape: BoxShape.circle,
                        border: Border.all(color: colorScheme.border),
                      ),
                      child: Center(
                        child: Text(
                          initials,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.foreground,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.name ?? 'Unknown User',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            roleDisplay,
                            style: TextStyle(fontSize: 12, color: colorScheme.mutedForeground),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
              child: Text(
                'PREFERENCES',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                  color: colorScheme.mutedForeground,
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  _SettingsTile(
                    title: 'Alert Thresholds',
                    icon: Icons.notifications_active_outlined,
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (context) => const AlertThresholdsDialog(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Only show user management if owner
          if (user?.role.toLowerCase() == 'owner') ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                child: Text(
                  'USER MANAGEMENT',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.2,
                    color: colorScheme.mutedForeground,
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    _SettingsTile(
                      title: 'Add Attendant',
                      icon: Icons.person_add_alt_1_outlined,
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => const AddAttendantDialog(),
                        );
                      },
                    ),
                    _SettingsTile(
                      title: 'Reset PIN',
                      icon: Icons.lock_reset_rounded,
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => const ResetPinDialog(),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 32, 20, 0),
              child: Column(
                children: [
                  ShadButton.outline(
                    width: double.infinity,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Padding(
                          padding: EdgeInsets.only(right: 8.0),
                          child: Icon(Icons.logout_rounded, size: 16),
                        ),
                        Text('Sign Out to Login'),
                      ],
                    ),
                    onPressed: () {
                      ref.read(authProvider.notifier).logout();
                      context.go(RouteConstants.login);
                    },
                  ),
                  if (user?.role.toLowerCase() == 'owner') ...[
                    const SizedBox(height: 12),
                    ShadButton.destructive(
                      width: double.infinity,
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Padding(
                            padding: EdgeInsets.only(right: 8.0),
                            child: Icon(Icons.delete_forever_rounded, size: 16),
                          ),
                          Text('Wipe App Data'),
                        ],
                      ),
                      onPressed: () {
                        showDialog(
                          context: context,
                          builder: (context) => const ResetAppDialog(),
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 100),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  final bool isLoading;

  const _SettingsTile({
    required this.title,
    required this.icon,
    this.onTap,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = ShadTheme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: colorScheme.background,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colorScheme.border),
          ),
          child: Row(
            children: [
              if (isLoading)
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(colorScheme.mutedForeground),
                  ),
                )
              else
                Icon(icon, size: 18, color: colorScheme.mutedForeground),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 18, color: colorScheme.mutedForeground),
            ],
          ),
        ),
      ),
    );
  }
}
