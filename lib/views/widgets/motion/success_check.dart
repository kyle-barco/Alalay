import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'motion.dart';

/// Scales a result icon in once. Meaning is always carried by the icon and a
/// text label too, never by this motion alone.
class SuccessCheck extends StatelessWidget {
  const SuccessCheck({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Motion.reduced(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.8, end: 1),
      duration: AlalayTheme.motionSlow,
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: child,
    );
  }
}
