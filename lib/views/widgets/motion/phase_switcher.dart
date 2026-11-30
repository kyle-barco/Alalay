import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'motion.dart';

/// Cross-fades (with a small upward slide) between phases of a screen.
/// Give the child a distinct key per phase so the switch is detected.
class PhaseSwitcher extends StatelessWidget {
  const PhaseSwitcher({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: Motion.duration(context),
      switchInCurve: AlalayTheme.motionCurve,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        alwaysIncludeSemantics: true,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.02),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: child,
    );
  }
}
