import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Content drawn on a yellow fill keeps the light theme's dark ink, even in
/// the dark theme (the Dark refs keep ink text on every yellow surface).
class LightSurface extends StatelessWidget {
  const LightSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (Theme.of(context).brightness == Brightness.light) return child;
    return Theme(data: AlalayTheme.lightCached, child: child);
  }
}
