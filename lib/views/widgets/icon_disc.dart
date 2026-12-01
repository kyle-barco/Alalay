import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';

/// A round icon marker used on cards, the lock screen and the reminder
/// alert. Decorative, so it is not read.
///
/// The default is a dark disc with a yellow glyph (hero use). [soft] is a
/// light tinted disc with a dark glyph, for rows inside lists.
class IconDisc extends StatelessWidget {
  const IconDisc({
    super.key,
    required this.icon,
    this.size = AlalayTheme.iconDisc,
    this.soft = false,
  });

  final AlalayGlyph icon;
  final double size;
  final bool soft;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // Soft: the white disc of list rows in the design refs.
        color: soft ? context.colors.surface : context.colors.inkDark,
        shape: BoxShape.circle,
      ),
      child: AlalayIcon(
        icon,
        size: size * (soft ? 0.45 : 0.55),
        color: soft ? context.colors.inkDark : AlalayTheme.accent,
      ),
    ),
  );
}
