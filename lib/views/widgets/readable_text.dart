import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/screen_reader_controller.dart';

/// A [Text] that highlights itself while [ScreenReaderController] is reading
/// its line aloud, and scrolls into view if off-screen.
///
/// Uses high-contrast tokens from [AlalayTheme] plus an underline so the
/// active line never relies on colour alone. Set [onAccentSurface] to true
/// when the text sits on a yellow [AlalayTheme.accent] fill.
class ReadableText extends StatefulWidget {
  const ReadableText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.onAccentSurface = false,
  });

  final String data;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;

  /// True when placed on a yellow [AlalayTheme.accent] background (inverts the
  /// highlight to dark fill with yellow text so contrast stays high).
  final bool onAccentSurface;

  @override
  State<ReadableText> createState() => _ReadableTextState();
}

class _ReadableTextState extends State<ReadableText> {
  bool _wasActive = false;

  bool _isActive(BuildContext context) {
    try {
      return context.select<ScreenReaderController, bool>(
        (r) => r.isSpeakingLine(widget.data),
      );
    } on ProviderNotFoundException {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final active = _isActive(context);
    if (active && !_wasActive) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (Scrollable.maybeOf(context) != null) {
          Scrollable.ensureVisible(
            context,
            alignment: 0.35,
            duration: const Duration(milliseconds: 220),
          );
        }
      });
    }
    _wasActive = active;

    final base = widget.style ?? DefaultTextStyle.of(context).style;
    final effectiveStyle = active
        ? base.copyWith(
            backgroundColor: widget.onAccentSurface
                ? AlalayTheme.discOnAccent
                : AlalayTheme.highlight,
            color: widget.onAccentSurface
                ? AlalayTheme.accent
                : AlalayTheme.onAccent,
            decoration: TextDecoration.underline,
            decorationColor: widget.onAccentSurface
                ? AlalayTheme.accent
                : AlalayTheme.onAccent,
            decorationThickness: 2,
          )
        : widget.style;

    return Text(
      widget.data,
      style: effectiveStyle,
      textAlign: widget.textAlign,
      maxLines: widget.maxLines,
      overflow: widget.overflow,
    );
  }
}
