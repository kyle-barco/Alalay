import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/motion.dart';

/// Three-way (or more) choice from the design refs (Settings, SetupListen,
/// MedEdit): a beige track with the selected segment as a yellow pill with
/// an ink border. Each segment is at least 48 dp tall.
///
/// No word is ever cut. Each label is measured at the senior's text size:
/// - every word fits an equal share: one row of equal segments (the refs);
/// - the words fit side by side: one row, each segment as wide as its word
///   (shrinking to [AlalayTheme.pillMinShrink] at most);
/// - otherwise the choices stack, one full-width pill each, and the track
///   grows (large text sizes).
///
/// [labels] are the visible words; [children] can replace them with custom
/// widgets (the "A A A" text-size picker), which always stay in one row.
/// [semanticLabels] default to [labels].
class PillSegments extends StatelessWidget {
  const PillSegments({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelected,
    this.children,
    this.semanticLabels,
  });

  final List<String> labels;
  final int selected;
  final ValueChanged<int> onSelected;
  final List<Widget>? children;
  final List<String>? semanticLabels;

  /// How [labels] are laid out in a track [width] wide: null means they
  /// stack; otherwise the flex of each segment in one row (all 1 when equal
  /// thirds fit, else each word's own width, so "Katamtaman" gets more room
  /// than "Mabilis").
  static List<int>? rowFlex({
    required List<String> labels,
    required double width,
    required TextStyle? style,
    required TextScaler scaler,
    required TextDirection direction,
  }) {
    if (labels.isEmpty) return const [];
    final pad = AlalayTheme.pillPadding.horizontal;
    final track = width - AlalayTheme.space4 * 2;
    final words = [
      for (final label in labels)
        _measure(label, style, scaler, direction) + pad,
    ];
    final widest = words.reduce((a, b) => a > b ? a : b);
    if (widest <= track / labels.length) {
      return List.filled(labels.length, 1);
    }
    final total = words.fold<double>(0, (a, b) => a + b);
    // A little shrink is fine; beyond that the words would be too small.
    if (total * AlalayTheme.pillMinShrink > track) return null;
    return [for (final w in words) w.ceil()];
  }

  static double _measure(
    String label,
    TextStyle? style,
    TextScaler scaler,
    TextDirection direction,
  ) {
    final painter = TextPainter(
      text: TextSpan(
        text: label,
        // The selected segment is bolder; measure the wider weight.
        style: style?.copyWith(fontWeight: FontWeight.w500),
      ),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    return width;
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return LayoutBuilder(
      builder: (context, constraints) {
        final flex = children != null
            ? List.filled(labels.length, 1)
            : rowFlex(
                labels: labels,
                width: constraints.maxWidth,
                style: style,
                scaler: MediaQuery.textScalerOf(context),
                direction: Directionality.of(context),
              );
        final stack = flex == null;
        final pills = [
          for (var i = 0; i < labels.length; i++)
            _Pill(
              label: labels[i],
              semanticLabel: (semanticLabels ?? labels)[i],
              selected: i == selected,
              onTap: () => onSelected(i),
              stacked: stack,
              style: style,
              child: children?[i],
            ),
        ];
        return Container(
          padding: const EdgeInsets.all(AlalayTheme.space4),
          decoration: BoxDecoration(
            color: context.colors.card,
            borderRadius: BorderRadius.circular(
              stack ? AlalayTheme.radiusCard : AlalayTheme.radiusPill,
            ),
          ),
          child: stack
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: pills,
                )
              : Row(
                  children: [
                    for (var i = 0; i < pills.length; i++)
                      Expanded(flex: flex[i], child: pills[i]),
                  ],
                ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.semanticLabel,
    required this.selected,
    required this.onTap,
    required this.stacked,
    required this.style,
    this.child,
  });

  final String label;
  final String semanticLabel;
  final bool selected;
  final VoidCallback onTap;
  final bool stacked;
  final TextStyle? style;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    // Ink on the yellow segment in both themes.
    final color = selected ? AlalayTheme.onAccent : context.colors.ink;
    final word = Text(
      label,
      textAlign: TextAlign.center,
      style: style?.copyWith(
        color: color,
        fontWeight: selected ? FontWeight.w500 : FontWeight.w400,
      ),
    );
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.duration(context),
          curve: AlalayTheme.motionCurve,
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.center,
          padding: AlalayTheme.pillPadding,
          decoration: ShapeDecoration(
            color: selected ? AlalayTheme.accent : Colors.transparent,
            shape: StadiumBorder(
              side: BorderSide(
                color: selected
                    ? context.colors.selectedEdge
                    : Colors.transparent,
                width: AlalayTheme.borderThin,
              ),
            ),
          ),
          child: DefaultTextStyle.merge(
            style: TextStyle(color: color),
            // Stacked pills have the full width, so the word wraps if it
            // ever must; in a row it may shrink a little (see needsStack).
            child: stacked
                ? word
                : FittedBox(fit: BoxFit.scaleDown, child: child ?? word),
          ),
        ),
      ),
    );
  }
}
