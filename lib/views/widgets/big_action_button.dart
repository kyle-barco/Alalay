import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// A large, full-width button with an icon, a label and an optional hint.
///
/// Used for the main actions on Home ("Ano ito?", "Magsalita") and in
/// Setup. Always has a Semantics label for TalkBack.
class BigActionButton extends StatelessWidget {
  const BigActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.hint,
    this.color = AlalayTheme.primary,
    this.height = 140,
  });

  final String label;
  final String? hint;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: hint == null ? label : '$label. $hint',
      excludeSemantics: true,
      child: SizedBox(
        width: double.infinity,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: ElevatedButton(
            onPressed: onPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: color,
              foregroundColor: AlalayTheme.onPrimary,
              padding: const EdgeInsets.all(20),
            ),
            // Icon and label share a row; the hint gets the full width below
            // so large text sizes wrap less.
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 48, color: AlalayTheme.onPrimary),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        label,
                        style: textTheme.headlineMedium?.copyWith(
                          color: AlalayTheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                if (hint != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    hint!,
                    style: textTheme.bodyMedium?.copyWith(
                      color: AlalayTheme.onPrimary,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
