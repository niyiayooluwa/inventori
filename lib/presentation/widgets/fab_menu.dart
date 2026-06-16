/// {@template fab_menu}
/// An expandable floating action button menu.
///
/// Provides quick access to common actions: Add Stock and Record Sale.
/// Expands upward when tapped, showing action buttons with labels.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/ui_providers.dart';

/// The expandable FAB menu.
class FabMenu extends ConsumerWidget {
  /// Creates a [FabMenu].
  const FabMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOpen = ref.watch(isFabOpenProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Add Stock action
        AnimatedOpacity(
          opacity: isOpen ? 1 : 0,
          duration: const Duration(milliseconds: 150),
          child: AnimatedSlide(
            offset: isOpen ? Offset.zero : const Offset(0, 0.2),
            duration: const Duration(milliseconds: 200),
            child: isOpen
                ? _FabAction(
                    label: 'Add Stock',
                    icon: Icons.add_box_rounded,
                    onTap: () {
                      ref.read(isFabOpenProvider.notifier).state = false;
                      // TODO: Show Add Stock modal
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Add Stock modal coming soon')),
                      );
                    },
                  )
                : const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 8),

        // Record Sale action
        AnimatedOpacity(
          opacity: isOpen ? 1 : 0,
          duration: const Duration(milliseconds: 150),
          child: AnimatedSlide(
            offset: isOpen ? Offset.zero : const Offset(0, 0.2),
            duration: const Duration(milliseconds: 200),
            child: isOpen
                ? _FabAction(
                    label: 'Record Sale',
                    icon: Icons.shopping_cart_rounded,
                    onTap: () {
                      ref.read(isFabOpenProvider.notifier).state = false;
                      context.push('/pos');
                    },
                  )
                : const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 16),

        // Main FAB
        GestureDetector(
          onTap: () {
            ref.read(isFabOpenProvider.notifier).state = !isOpen;
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: isOpen
                  ? ShadTheme.of(context).colorScheme.muted
                  : ShadTheme.of(context).colorScheme.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Icon(
                isOpen ? Icons.close : Icons.add_rounded,
                key: ValueKey(isOpen),
                color: Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A single action button in the FAB menu.
class _FabAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _FabAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: ShadTheme.of(context).colorScheme.border,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 4,
                offset: const Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            label,
            style: ShadTheme.of(context).textTheme.small.copyWith(
                  fontWeight: FontWeight.w500,
                ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(
                color: ShadTheme.of(context).colorScheme.border,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 4,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Icon(
              icon,
              size: 20,
              color: ShadTheme.of(context).colorScheme.primary,
            ),
          ),
        ),
      ],
    );
  }
}
