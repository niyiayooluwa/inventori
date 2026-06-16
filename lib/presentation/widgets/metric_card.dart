/// {@template metric_card}
/// A card widget displaying a single business metric.
///
/// Used on the dashboard to show Gross Sales, Profit, etc.
/// Features a label, value, optional subtitle, and an icon.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// A card displaying a business metric.
class MetricCard extends StatelessWidget {
  /// The label of the metric (e.g., "Gross Sales").
  final String label;

  /// The value of the metric (e.g., "₦45,500").
  final String value;

  /// The icon to display.
  final IconData icon;

  /// Optional subtitle (e.g., "24 transactions").
  final String? subtitle;

  /// Creates a [MetricCard].
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: ShadTheme.of(context).colorScheme.border,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: ShadTheme.of(context).textTheme.small.copyWith(
                      fontWeight: FontWeight.w600,
                      color: ShadTheme.of(context).colorScheme.mutedForeground,
                      letterSpacing: 0.5,
                    ),
              ),
              Icon(
                icon,
                size: 16,
                color: ShadTheme.of(context).colorScheme.mutedForeground,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: ShadTheme.of(context).textTheme.h3.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          if (subtitle != null)
            Text(
              subtitle!,
              style: ShadTheme.of(context).textTheme.small.copyWith(
                    color: ShadTheme.of(context).colorScheme.mutedForeground,
                    letterSpacing: 0.5,
                  ),
            ),
        ],
      ),
    );
  }
}
