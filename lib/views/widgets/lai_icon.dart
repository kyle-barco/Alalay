import 'package:flutter/material.dart';

/// Lai's mark from the design refs: a speech bubble holding sound bars.
/// Decorative; the control around it carries the label.
class LaiIcon extends StatelessWidget {
  const LaiIcon({super.key, this.size = 28, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? IconTheme.of(context).color;
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(Icons.chat_bubble_outline, size: size, color: c),
            Padding(
              padding: EdgeInsets.only(bottom: size * 0.06),
              child: Icon(Icons.graphic_eq, size: size * 0.5, color: c),
            ),
          ],
        ),
      ),
    );
  }
}
