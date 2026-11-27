import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Full-width launcher row: icon disc, title, hint and a chevron. Yellow when
/// [primary], beige otherwise (Features screen in the design refs).
class FeatureRow extends StatelessWidget {
  const FeatureRow({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onPressed,
    this.primary = false,
  });

  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fill = primary ? AlalayTheme.accent : AlalayTheme.card;
    final radius = BorderRadius.circular(AlalayTheme.radiusAction);
    return Semantics(
      button: true,
      label: '$label. $hint',
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlalayTheme.minButtonHeight * 1.5,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AlalayTheme.space16),
              child: Row(
                children: [
                  Container(
                    width: AlalayTheme.iconDisc,
                    height: AlalayTheme.iconDisc,
                    decoration: BoxDecoration(
                      color: primary
                          ? AlalayTheme.inkDark
                          : AlalayTheme.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 32,
                      color: primary ? AlalayTheme.accent : AlalayTheme.ink,
                    ),
                  ),
                  const SizedBox(width: AlalayTheme.space16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: text.titleLarge),
                        Text(hint, style: text.bodySmall),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AlalayTheme.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
