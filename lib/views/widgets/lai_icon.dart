import 'package:flutter/material.dart';

import 'alalay_icons.dart';

/// Lai's mark from the design refs: a round speech bubble holding sound
/// bars. Decorative; the control around it carries the label.
class LaiIcon extends StatelessWidget {
  const LaiIcon({super.key, this.size = 28, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) =>
      AlalayIcon(AlalayGlyph.lai, size: size, color: color);
}
