import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';

/// Half-width action card on Home: icon disc, label, subtitle.
///
/// Yellow with an ink disc. [soft] is the second card ("Magsalita"): also
/// yellow in light, but grey with a yellow disc in dark (Home-Dark).
class HomeActionCard extends StatelessWidget {
  const HomeActionCard({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onPressed,
    this.soft = false,
  });

  final String label;
  final String hint;
  final AlalayGlyph icon;
  final VoidCallback onPressed;
  final bool soft;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AlalayTheme.radiusCardLg);
    final fill = soft ? c.accentSoft : AlalayTheme.accent;
    final ink = soft ? c.onAccentSoft : AlalayTheme.onAccent;
    final disc = soft ? c.discOnAccentSoft : AlalayTheme.discOnAccent;
    final glyph = soft ? c.iconOnAccentSoftDisc : AlalayTheme.accent;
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
              minHeight: AlalayTheme.homeCardHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.all(AlalayTheme.homeCardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: AlalayTheme.iconDisc,
                    height: AlalayTheme.iconDisc,
                    decoration: BoxDecoration(
                      color: disc,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AlalayIcon(
                      icon,
                      size: AlalayTheme.homeCardGlyph,
                      color: glyph,
                    ),
                  ),
                  const SizedBox(height: AlalayTheme.space16),
                  Text(label, style: text.headlineSmall?.copyWith(color: ink)),
                  Text(hint, style: text.bodyMedium?.copyWith(color: ink)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
