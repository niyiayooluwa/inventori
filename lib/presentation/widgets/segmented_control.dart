/// {@template segmented_control}
/// A segmented control widget for navigating between tabs.
///
/// Mimics the iOS-style segmented control with smooth transitions.
/// Used in the dashboard for switching between Overview, Stock, History, and Settings.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:shadcn_ui/shadcn_ui.dart';
import 'package:inventori/presentation/providers/ui_providers.dart';

/// A segmented control widget.
///
/// Takes a map of [AppTab] to display names and highlights the selected tab.
class SegmentedControl extends ConsumerWidget {
  /// The tabs to display, mapped from [AppTab] to their display name.
  final Map<AppTab, String> tabs;

  /// Creates a [SegmentedControl].
  const SegmentedControl({
    super.key,
    required this.tabs,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedTabProvider);

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: ShadTheme.of(context).colorScheme.muted,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: tabs.entries.map((entry) {
          final isSelected = selected == entry.key;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                ref.read(selectedTabProvider.notifier).state = entry.key;
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: isSelected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(6),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ]
                      : null,
                ),
                child: Text(
                  entry.value,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: isSelected
                        ? ShadTheme.of(context).colorScheme.primary
                        : ShadTheme.of(context).colorScheme.mutedForeground,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
