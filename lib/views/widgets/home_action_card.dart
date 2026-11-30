import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/press_scale.dart';

/// Yellow half-width action card on Home: icon disc, label, subtitle.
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
    final radius = BorderRadius.circular(AlalayTheme.radiusCardLg);
    return Semantics(
      button: true,
      label: '$label. $hint',
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: AlalayTheme.accent,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AlalayTheme.homeCardHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AlalayTheme.space16 + 2),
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
                      child: Icon(icon, size: 28, color: AlalayTheme.accent),
                    ),
                    const SizedBox(height: AlalayTheme.space16),
                    Text(label, style: text.titleLarge),
                    Text(hint, style: text.bodySmall),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
