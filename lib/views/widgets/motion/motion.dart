import 'package:flutter/widgets.dart';

import '../../../config/theme.dart';

/// Single switch for reduced motion. Every animated widget asks this helper
/// for its duration, so "Remove animations" turns all motion off at once and
/// no state ever depends on an animation finishing.
abstract final class Motion {
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d] normally, [Duration.zero] when the device asks for no animations.
  static Duration duration(BuildContext context, [Duration? d]) =>
      reduced(context) ? Duration.zero : (d ?? AlalayTheme.motionBase);
}
