/// {@template numeric_keypad_file}
/// Provides a reusable custom numeric keypad widget.
///
/// Layer: **Presentation**
///
/// This file contains the [NumericKeypad] widget, which is a stateless UI component
/// used for entering PINs or arbitrary numeric values across the application.
/// It encapsulates the layout and interaction for a standard 0-9 dial pad with
/// backspace and submit functionality.
///
/// Responsibilities:
///   - Render a grid of numeric keys (1-9 and 0).
///   - Render action keys for backspace and submission.
///   - Delegate all interaction events to provided callbacks.
///
/// Relationships:
///   - Used by various authentication or transaction screens that require PIN input
///     or numeric data entry where the native keyboard is not desired.
/// {@endtemplate}
import 'package:flutter/material.dart';

/// {@template numeric_keypad}
/// A numeric keypad widget for entering PINs or numeric values.
///
/// Pattern: **Presentational Stateless Widget**
///
/// This widget displays a standard 0-9 numeric pad with backspace
/// and submit buttons. It owns no state and performs no business logic.
/// All actions are propagated up to the parent via callback functions.
///
/// What it manages:
///   - The visual layout of the keypad grid.
///   - Touch feedback and styling for individual keys.
///
/// What it does NOT do:
///   - It does not maintain the entered string/PIN state.
///   - It does not perform any validation.
///
/// Gotchas:
///   - The keypad has fixed dimensions for its keys (`width: 70, height: 70`),
///     which may need responsive adjustments if used on very small or very large screens.
/// {@endtemplate}
class NumericKeypad extends StatelessWidget {
  /// Callback triggered when a numeric key (0-9) is pressed.
  /// Passes the pressed numeric character as a string.
  final Function(String) onKeyPressed;

  /// Callback triggered when the backspace key is pressed.
  /// Typically used by the parent to remove the last character of the input.
  final VoidCallback onBackspace;

  /// Callback triggered when the submit (check) key is pressed.
  /// Typically used to finalize the input and proceed with an action (e.g., login).
  final VoidCallback onSubmit;

  /// Creates a [NumericKeypad].
  ///
  /// Requires [onKeyPressed], [onBackspace], and [onSubmit] callbacks.
  ///
  /// Parameters:
  ///   [key] - Optional key for widget identification.
  ///   [onKeyPressed] - Required callback invoked when a number key is tapped.
  ///   [onBackspace] - Required callback invoked when the backspace key is tapped.
  ///   [onSubmit] - Required callback invoked when the submit key is tapped.
  const NumericKeypad({
    super.key,
    required this.onKeyPressed,
    required this.onBackspace,
    required this.onSubmit,
  });

  /// Builds the visual representation of the numeric keypad.
  ///
  /// Parameters:
  ///   [context] - The build context provided by Flutter.
  ///
  /// Returns: A [Container] representing the entire keypad layout.
  ///
  /// Throws: Nothing.
  ///
  /// NOTE: The layout uses a fixed [Column] and [Row] structure for simplicity
  ///       rather than a [GridView], ensuring tight control over spacing and alignment.
  @override
  Widget build(BuildContext context) {
    // We use a Container with padding to give the keypad breathing room from screen edges.
    return Container(
      padding: const EdgeInsets.all(16.0),
      // MainAxisSize.min ensures the keypad takes only the vertical space it needs.
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow(['1', '2', '3']),
          // Fixed vertical spacing between rows ensures consistent layout.
          const SizedBox(height: 16),
          _buildRow(['4', '5', '6']),
          const SizedBox(height: 16),
          _buildRow(['7', '8', '9']),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildKey(icon: Icons.backspace_outlined, onTap: onBackspace),
              _buildKey(text: '0', onTap: () => onKeyPressed('0')),
              _buildKey(icon: Icons.check, onTap: onSubmit),
            ],
          ),
        ],
      ),
    );
  }

  /// Helper method to build a single row of numeric keys.
  ///
  /// Parameters:
  ///   [keys] - A list of string representations for the numbers to display in this row.
  ///
  /// Returns: A [Row] widget containing the constructed keys.
  ///
  /// Throws: Nothing.
  ///
  /// NOTE: This reduces boilerplate by mapping a list of strings directly to widgets.
  Widget _buildRow(List<String> keys) {
    // Space evenly distributes the keys across the available horizontal space.
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map((key) {
        return _buildKey(text: key, onTap: () => onKeyPressed(key));
      }).toList(),
    );
  }

  /// Helper method to construct an individual keypad button.
  ///
  /// Can render either a text-based key (for numbers) or an icon-based key
  /// (for backspace and submit).
  ///
  /// Parameters:
  ///   [text] - Optional string to display if this is a numeric key.
  ///   [icon] - Optional icon to display if this is an action key.
  ///   [onTap] - Required callback to execute when this key is tapped.
  ///
  /// Returns: A [Material] widget wrapped around an [InkWell] for touch feedback.
  ///
  /// Throws: Nothing.
  ///
  /// NOTE: Either [text] or [icon] must be provided. If [text] is non-null,
  ///       it takes precedence over [icon].
  Widget _buildKey({
    String? text,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    // Material with transparent color is needed for InkWell ripple effect to show
    // correctly within the circular border.
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        // Match the border radius to the Container's shape so the ripple effect is circular.
        borderRadius: BorderRadius.circular(40),
        child: Container(
          width: 70,
          height: 70,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.grey.shade300),
          ),
          child: text != null
              ? Text(
                  text,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                )
              // Fallback to icon if text is null.
              : Icon(icon, size: 28),
        ),
      ),
    );
  }
}
