import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'motion.dart';

/// One-shot entrance: fades in and rises a few pixels. [index] staggers
/// siblings by 40 ms each, capped so a list never takes long to appear.
class FadeSlideIn extends StatelessWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    final delay = Duration(milliseconds: 40 * index.clamp(0, 6));
    final total = AlalayTheme.motionBase + delay;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.3, end: 1),
      duration: total,
      curve: Interval(
        delay.inMilliseconds / total.inMilliseconds,
        1,
        curve: AlalayTheme.motionCurve,
      ),
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(
          offset: Offset(0, (1 - t) * AlalayTheme.enterOffset),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
