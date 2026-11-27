import 'package:flutter/material.dart';

import '../../config/theme.dart';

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

  final IconData icon;
  final double size;
  final bool soft;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        // Soft: the white disc of list rows in the design refs.
        color: soft ? AlalayTheme.surface : AlalayTheme.inkDark,
        shape: BoxShape.circle,
      ),
      child: Icon(
        icon,
        size: size * (soft ? 0.45 : 0.55),
        color: soft ? AlalayTheme.inkDark : AlalayTheme.accent,
      ),
    ),
  );
}
