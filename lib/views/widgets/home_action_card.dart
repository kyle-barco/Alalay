import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Yellow half-width action card on Home: icon disc, bold label, subtitle.
class HomeActionCard extends StatelessWidget {
  const HomeActionCard({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onPressed,
  });

  final String label;
  final String hint;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label. $hint',
      excludeSemantics: true,
      child: Material(
        color: AlalayTheme.accent,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusAction),
        child: InkWell(
          borderRadius: BorderRadius.circular(AlalayTheme.radiusAction),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlalayTheme.minButtonHeight * 2,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AlalayTheme.space16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AlalayTheme.iconDisc,
                    height: AlalayTheme.iconDisc,
                    decoration: const BoxDecoration(
                      color: AlalayTheme.inkDark,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 32, color: AlalayTheme.accent),
                  ),
                  const SizedBox(height: AlalayTheme.space12),
                  Text(label, style: text.titleLarge),
                  Text(hint, style: text.labelSmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
