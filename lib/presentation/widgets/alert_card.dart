/// {@template alert_card}
/// A card widget displaying a system alert.
///
/// Used on the dashboard for low stock and expiry warnings.
/// Features an icon, title, description, and dismiss button.
/// {@endtemplate}
import 'package:flutter/material.dart';
import 'package:shadcn_ui/shadcn_ui.dart';

/// A card displaying an alert.
class AlertCard extends StatelessWidget {
  /// The title of the alert (e.g., "Low Stock").
  final String title;

  /// The description of the alert.
  final String description;

  /// The icon to display.
  final IconData icon;

  /// The colour of the alert (red for low stock, amber for expiry).
  final Color color;

  /// The background colour of the alert.
  final Color bgColor;

  /// Callback when the dismiss button is tapped.
  final VoidCallback onDismiss;

  /// Creates an [AlertCard].
  const AlertCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    required this.bgColor,
    required this.onDismiss,
  });

  /// Factory constructor for a low stock alert.
  factory AlertCard.lowStock({
    required String productName,
    required double currentQty,
    required double threshold,
    required VoidCallback onDismiss,
  }) {
    return AlertCard(
      title: 'Low Stock',
      description: '$productName is down to ${currentQty.toStringAsFixed(1)} units. Threshold is ${threshold.toStringAsFixed(1)}.',
      icon: Icons.warning_amber_rounded,
      color: ShadZincColorScheme.light().destructive,
      bgColor: const Color(0xFFFEF2F2),
      onDismiss: onDismiss,
    );
  }

  /// Factory constructor for an expiry alert.
  factory AlertCard.expiry({
    required String productName,
    required String expiryDate,
    required VoidCallback onDismiss,
  }) {
    return AlertCard(
      title: 'Approaching Expiry',
      description: '$productName expires in $expiryDate.',
      icon: Icons.calendar_today,
      color: const Color(0xFFF59E0B),
      bgColor: const Color(0xFFFFFBEB),
      onDismiss: onDismiss,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  description,
                  style: ShadTheme.of(context).textTheme.small.copyWith(
                        color: ShadTheme.of(context).colorScheme.foreground,
                      ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onDismiss,
            child: Icon(
              Icons.close,
              size: 16,
              color: ShadTheme.of(context).colorScheme.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }
}
