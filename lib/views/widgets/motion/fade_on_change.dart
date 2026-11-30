import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';
import 'motion.dart';

/// Briefly fades [child] back in whenever [value] changes, without rebuilding
/// or re-keying it (so an IndexedStack keeps every tab's state).
class FadeOnChange extends StatefulWidget {
  const FadeOnChange({super.key, required this.value, required this.child});

  final Object value;
  final Widget child;

  @override
  State<FadeOnChange> createState() => _FadeOnChangeState();
}

class _FadeOnChangeState extends State<FadeOnChange>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AlalayTheme.motionBase,
    value: 1,
  );
  late final Animation<double> _opacity = Tween<double>(begin: 0.5, end: 1)
      .animate(
        CurvedAnimation(parent: _controller, curve: AlalayTheme.motionCurve),
      );

  @override
  void didUpdateWidget(FadeOnChange old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value && !Motion.reduced(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _opacity, child: widget.child);
}
