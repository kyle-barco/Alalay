import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Picks readable clock, Wi-Fi and battery icons for what lies behind the
/// phone's status bar. The innermost one under the bar wins.
///
/// Flutter keeps the last style it was given, so the app needs the default
/// constructor at its root: without it the white icons of a dark header
/// would stay on the next light page.
class StatusBarIcons extends StatelessWidget {
  /// Icons for the theme's page colour.
  const StatusBarIcons({super.key, required this.child}) : _onDark = false;

  /// White icons, for a header or screen that is dark in both themes.
  const StatusBarIcons.onDark({super.key, required this.child})
    : _onDark = true;

  final Widget child;
  final bool _onDark;

  @override
  Widget build(BuildContext context) {
    final dark = _onDark || Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
      child: child,
    );
  }
}
