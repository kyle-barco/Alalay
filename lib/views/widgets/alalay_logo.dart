import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Colour pairs from the brand sheet.
enum AlalayLogoTone {
  /// White letters, gold `i`: on the dark header.
  reversed,

  /// Ink letters, gold `i`: on light surfaces.
  ink,

  /// Ink letters, white `i`: on a gold fill (the gold app icon).
  onGold,

  /// One colour for everything (16 px and the notification icon).
  mono,
}

/// The brand mark ("ai") or wordmark ("alalai"), drawn from the brand SVG:
/// Baloo 2 ExtraBold letters and a stroked `i` with two dots.
///
/// [size] is the visible height of the mark, or the font size of the
/// wordmark. Decorative: it has no semantics and ignores the text scale.
class AlalayLogo extends StatelessWidget {
  const AlalayLogo({
    super.key,
    this.size = 40,
    this.tone = AlalayLogoTone.reversed,
    this.color,
  }) : wordmark = false;

  const AlalayLogo.wordmark({
    super.key,
    this.size = 56,
    this.tone = AlalayLogoTone.reversed,
    this.color,
  }) : wordmark = true;

  final double size;
  final AlalayLogoTone tone;
  final bool wordmark;

  /// Only for [AlalayLogoTone.mono].
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final (letter, mark) = AlalayLogoPainter.colorsFor(tone, color);
    final painter = AlalayLogoPainter(
      letter: letter,
      mark: mark,
      wordmark: wordmark,
    );
    return ExcludeSemantics(
      child: CustomPaint(
        size: wordmark
            ? Size(
                size * AlalayLogoPainter.wordWidth,
                size * AlalayLogoPainter.wordHeight,
              )
            : Size(size * AlalayLogoPainter.markAspect, size),
        painter: painter,
      ),
    );
  }
}

/// Paints the mark or wordmark scaled to the canvas size.
///
/// Geometry is copied from the brand SVG (a 120x120 box): the `a` is set at
/// 115 px, right edge at x 81.52, baseline y 104; the `i` group is scaled
/// 1.0268 and moved (5.3, -8.95), with a 15.68-wide stroke
/// `M86 104 V84 Q86 62 72 60` and dots at (62,37) r11 and (73,28) r6.
class AlalayLogoPainter extends CustomPainter {
  const AlalayLogoPainter({
    required this.letter,
    required this.mark,
    this.wordmark = false,
    this.fullBox = false,
  });

  final Color letter;
  final Color mark;
  final bool wordmark;

  /// Paint the whole 120x120 SVG box (app icons) instead of only the
  /// visible bounds of the mark.
  final bool fullBox;

  static const String fontFamily = 'Baloo2Logo';

  /// Visible bounds of the mark inside the 120x120 box.
  static const Rect markBounds = Rect.fromLTRB(22, 13.5, 102, 106);
  static double get markAspect => markBounds.width / markBounds.height;

  /// Wordmark bounds in font-size units, measured from the brand sheet at
  /// 84 px and 64 px: the `i` group sits 1.5373 em right of the text start
  /// and 0.9805 em above the baseline, scaled by em/112.
  static const double _wordLeft = 0.028;
  static const double _wordTop = 0.7841;
  static const double wordWidth = 2.3752 - _wordLeft;
  static const double wordHeight = _wordTop + 0.0181;
  static const double _markDx = 1.5373;
  static const double _markDy = -0.9805;

  static (Color letter, Color mark) colorsFor(
    AlalayLogoTone tone,
    Color? mono,
  ) => switch (tone) {
    AlalayLogoTone.reversed => (AlalayTheme.brandPaper, AlalayTheme.brandGold),
    AlalayLogoTone.ink => (AlalayTheme.brandInk, AlalayTheme.brandGold),
    AlalayLogoTone.onGold => (AlalayTheme.brandInk, AlalayTheme.brandPaper),
    AlalayLogoTone.mono => (
      mono ?? AlalayTheme.brandInk,
      mono ?? AlalayTheme.brandInk,
    ),
  };

  @override
  void paint(Canvas canvas, Size size) {
    if (wordmark) {
      _paintWordmark(canvas, size);
    } else {
      _paintMark(canvas, size);
    }
  }

  void _paintMark(Canvas canvas, Size size) {
    final box = fullBox ? const Rect.fromLTWH(0, 0, 120, 120) : markBounds;
    canvas.save();
    canvas.scale(size.width / box.width, size.height / box.height);
    canvas.translate(-box.left, -box.top);
    final a = _letters('a', 115);
    final baseline = a.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    a.paint(canvas, Offset(81.52 - a.width, 104 - baseline));
    canvas.translate(5.3, -8.95);
    canvas.scale(1.0268);
    _paintI(canvas);
    canvas.restore();
  }

  void _paintWordmark(Canvas canvas, Size size) {
    final em = size.height / wordHeight;
    canvas.save();
    // Origin at the text start on the baseline.
    canvas.translate(-_wordLeft * em, _wordTop * em);
    final text = _letters('alala', em);
    final baseline = text.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    text.paint(canvas, Offset(0, -baseline));
    canvas.translate(_markDx * em, _markDy * em);
    canvas.scale(em / 112);
    _paintI(canvas);
    canvas.restore();
  }

  TextPainter _letters(String s, double fontSize) => TextPainter(
    text: TextSpan(
      text: s,
      style: TextStyle(
        fontFamily: fontFamily,
        fontSize: fontSize,
        height: 1,
        color: letter,
      ),
    ),
    textDirection: TextDirection.ltr,
    textScaler: TextScaler.noScaling,
  )..layout();

  void _paintI(Canvas canvas) {
    final stem = Path()
      ..moveTo(86, 104)
      ..lineTo(86, 84)
      ..quadraticBezierTo(86, 62, 72, 60);
    canvas.drawPath(
      stem,
      Paint()
        ..color = mark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15.68
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final dot = Paint()..color = mark;
    canvas.drawCircle(const Offset(62, 37), 11, dot);
    canvas.drawCircle(const Offset(73, 28), 6, dot);
  }

  @override
  bool shouldRepaint(AlalayLogoPainter old) =>
      old.letter != letter ||
      old.mark != mark ||
      old.wordmark != wordmark ||
      old.fullBox != fullBox;
}
