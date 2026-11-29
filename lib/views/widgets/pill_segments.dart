import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/motion.dart';

/// Three-way (or more) choice from the design refs (Settings, SetupListen,
/// MedEdit): a beige track with the selected segment as a yellow pill with
/// an ink border. Each segment is at least 48 dp tall.
///
/// [labels] are the visible words; [children] can replace them with custom
/// widgets (the "A A A" text-size picker). [semanticLabels] default to
/// [labels].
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(AlalayTheme.space4),
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selected,
                label: (semanticLabels ?? labels)[i],
                excludeSemantics: true,
                child: InkWell(
                  customBorder: const StadiumBorder(),
                  onTap: () => onSelected(i),
                  child: AnimatedContainer(
                    duration: Motion.duration(context),
                    curve: AlalayTheme.motionCurve,
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AlalayTheme.space4,
                    ),
                    decoration: ShapeDecoration(
                      color: i == selected
                          ? AlalayTheme.accent
                          : Colors.transparent,
                      shape: StadiumBorder(
                        side: BorderSide(
                          color: i == selected
                              ? context.colors.selectedEdge
                              : Colors.transparent,
                          width: AlalayTheme.borderThin,
                        ),
                      ),
                    ),
                    // Ink on the yellow segment in both themes.
                    child: DefaultTextStyle.merge(
                      style: TextStyle(
                        color: i == selected
                            ? AlalayTheme.onAccent
                            : context.colors.ink,
                      ),
                      child:
                          children?[i] ??
                          Text(
                            labels[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.labelMedium?.copyWith(
                              color: i == selected
                                  ? AlalayTheme.onAccent
                                  : context.colors.ink,
                              fontWeight: i == selected
                                  ? FontWeight.w500
                                  : FontWeight.w400,
                            ),
                          ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
