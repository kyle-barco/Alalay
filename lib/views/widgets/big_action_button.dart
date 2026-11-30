import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/press_scale.dart';

/// A large, full-width button with an icon, a label and an optional hint.
///
/// Used for the main actions on Home ("Ano ito?", "Magsalita") and in
/// Setup. Always has a Semantics label for TalkBack. The default fill is the
/// yellow accent; text and icon colours follow the fill so they stay legible.
class BigActionButton extends StatelessWidget {
  const BigActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.hint,
    this.color = AlalayTheme.accent,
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
    final fg = AlalayTheme.onColor(color);
    // A dark disc holds the icon on light fills; a light one on dark fills.
    final disc = fg == AlalayTheme.ink ? AlalayTheme.inkDark : AlalayTheme.card;
    final glyph = fg == AlalayTheme.ink ? AlalayTheme.accent : AlalayTheme.ink;
    return Semantics(
      button: true,
      label: hint == null ? label : '$label. $hint',
      excludeSemantics: true,
      child: SizedBox(
        width: double.infinity,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: height),
          child: PressScale(
            enabled: onPressed != null,
            child: ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: fg,
                elevation: 0,
                padding: const EdgeInsets.all(AlalayTheme.space16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
                ),
              ),
              // Icon and label share a row; the hint gets the full width below
              // so large text sizes wrap less.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: AlalayTheme.iconDisc,
                        height: AlalayTheme.iconDisc,
                        decoration: BoxDecoration(
                          color: disc,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(icon, size: 36, color: glyph),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          label,
                          style: textTheme.headlineMedium?.copyWith(color: fg),
                        ),
                      ),
                    ],
                  ),
                  if (hint != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      hint!,
                      style: textTheme.bodyMedium?.copyWith(color: fg),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
