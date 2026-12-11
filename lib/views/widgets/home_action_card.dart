import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';
import 'readable_text.dart';

/// Half-width action card on Home: icon disc, label, subtitle.
///
/// Yellow with an ink disc. [soft] is the second card ("Magsalita"): also
/// yellow in light, but grey with a yellow disc in dark (Home-Dark).
class HomeActionCard extends StatelessWidget {
  const HomeActionCard({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onPressed,
    this.soft = false,
    this.wide = false,
  });

  final String label;
  final String hint;
  final AlalayGlyph icon;
  final VoidCallback onPressed;
  final bool soft;

  /// Full-width row (disc left, words right) for large text sizes, where a
  /// half-width card would break "Magsalita" or "Kausapin" mid-word.
  final bool wide;

  /// Whether [labels] and [hints] fit half-width cards [width] wide at the
  /// senior's text size: every title on one line and no hint word wider
  /// than the card.
  static bool fitsHalf({
    required BuildContext context,
    required double width,
    required List<String> labels,
    required List<String> hints,
  }) {
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final inner = width - AlalayTheme.homeCardPadding * 2;
    double measure(String s, TextStyle? style) {
      final painter = TextPainter(
        text: TextSpan(text: s, style: style),
        textDirection: direction,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final w = painter.width;
      painter.dispose();
      return w;
    }

    for (final label in labels) {
      if (measure(label, text.headlineSmall) > inner) return false;
    }
    for (final hint in hints) {
      for (final word in hint.split(' ')) {
        if (measure(word, text.bodyMedium) > inner) return false;
      }
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AlalayTheme.radiusCardLg);
    final fill = soft ? c.accentSoft : AlalayTheme.accent;
    final ink = soft ? c.onAccentSoft : AlalayTheme.onAccent;
    final disc = soft ? c.discOnAccentSoft : AlalayTheme.discOnAccent;
    final glyph = soft ? c.iconOnAccentSoftDisc : AlalayTheme.accent;
    final discWidget = Container(
      width: AlalayTheme.iconDisc,
      height: AlalayTheme.iconDisc,
      decoration: BoxDecoration(color: disc, shape: BoxShape.circle),
      alignment: Alignment.center,
      child: AlalayIcon(icon, size: AlalayTheme.homeCardGlyph, color: glyph),
    );
    final words = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        // A title never breaks mid-word: at the very largest sizes it
        // shrinks to its line instead.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: ReadableText(
            label,
            maxLines: 1,
            onAccentSurface: fill == AlalayTheme.accent,
            style: text.headlineSmall?.copyWith(color: ink),
          ),
        ),
        ReadableText(
          hint,
          onAccentSurface: fill == AlalayTheme.accent,
          style: text.bodyMedium?.copyWith(color: ink),
        ),
      ],
    );
    return Semantics(
      button: true,
      label: '$label. $hint',
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: wide ? 0 : AlalayTheme.homeCardHeight,
            ),
            child: Padding(
              padding: wide
                  ? AlalayTheme.homeCardWidePadding
                  : const EdgeInsets.all(AlalayTheme.homeCardPadding),
              child: wide
                  ? Row(
                      children: [
                        discWidget,
                        const SizedBox(width: AlalayTheme.space16),
                        Expanded(child: words),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        discWidget,
                        const SizedBox(height: AlalayTheme.space16),
                        words,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
