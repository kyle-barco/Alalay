import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'fade_slide_in.dart';
import 'motion.dart';

/// Smoothly shows or hides a block that appears conditionally. Hidden content
/// is removed from the tree, so hidden controls never take focus or semantics.
class AnimatedReveal extends StatelessWidget {
  const AnimatedReveal({super.key, required this.show, required this.child});

  final bool show;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: Motion.duration(context),
      curve: AlalayTheme.motionCurve,
      alignment: Alignment.topCenter,
      child: show
          ? FadeSlideIn(child: child)
          : const SizedBox(width: double.infinity),
    );
  }
}
