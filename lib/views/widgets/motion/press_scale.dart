import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'motion.dart';

/// Gentle press feedback: shrinks the child slightly while a finger is down.
/// Purely visual; the wrapped button still handles the tap itself.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (mounted && widget.enabled && _down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? AlalayTheme.pressScale : 1,
        duration: Motion.duration(context, AlalayTheme.motionFast),
        curve: AlalayTheme.motionCurve,
        child: widget.child,
      ),
    );
  }
}
