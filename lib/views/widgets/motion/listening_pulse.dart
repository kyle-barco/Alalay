import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'motion.dart';

/// Rings grow outward once when listening starts, then hold. No looping, so
/// it never distracts and pumpAndSettle can finish.
class ListeningPulse extends StatelessWidget {
  const ListeningPulse({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: AlalayTheme.motionCurve,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: child,
    );
  }
}
