import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Keeps the app in a centred column of at most
/// [AlalayTheme.maxContentWidth] on a wide screen (iPad, Android tablet).
/// The layouts are drawn for phones, so stretched across a tablet the
/// buttons and lines get too long to scan.
///
/// Inside the column [MediaQuery] reports the column's width, so screens
/// that size themselves from the screen width see a phone-wide screen. On a
/// phone it adds nothing.
class ContentColumn extends StatelessWidget {
  const ContentColumn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final width = media.size.width;
    if (width <= AlalayTheme.maxContentWidth) return child;
    final columnWidth = math.min(width, AlalayTheme.maxContentWidth);
    return ColoredBox(
      color: context.colors.background,
      child: Center(
        child: SizedBox(
          width: columnWidth,
          child: MediaQuery(
            data: media.copyWith(size: Size(columnWidth, media.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
