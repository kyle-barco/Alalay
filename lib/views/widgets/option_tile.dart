import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';

/// Selectable option card from the design refs (SetupMeds, SetupPhone, Main):
/// beige with an empty circle; when [selected], yellow with an ink border and
/// a filled check, so the state never rests on colour alone.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.subtitle,
    this.outlined = false,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  /// Small second line under [child] ("Idikit lang ang daliri").
  final String? subtitle;

  /// White card with a soft border (SetupRead); yellow with an ink border
  /// when selected.
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AlalayTheme.radiusListCard);
    // Children use colourless styles and take this colour: ink on yellow in
    // both themes.
    final ink = selected ? AlalayTheme.onAccent : context.colors.ink;
    return Material(
      textStyle: TextStyle(color: ink, fontFamily: 'Poppins'),
      color: selected
          ? AlalayTheme.accent
          : outlined
          ? context.colors.surface
          : context.colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected
              ? context.colors.selectedEdge
              : outlined
              ? context.colors.outlineSoft
              : context.colors.card,
          width: selected ? AlalayTheme.borderThin * 1.5 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AlalayTheme.minButtonHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.space16,
              vertical: AlalayTheme.space12,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      child,
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: ink),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AlalayTheme.space12),
                selected
                    ? Container(
                        width: AlalayTheme.space24 + AlalayTheme.space4,
                        height: AlalayTheme.space24 + AlalayTheme.space4,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: AlalayTheme.discOnAccent,
                          shape: BoxShape.circle,
                        ),
                        child: const AlalayIcon(
                          AlalayGlyph.check,
                          size: 18,
                          color: AlalayTheme.accent,
                        ),
                      )
                    : Icon(
                        Icons.circle_outlined,
                        size: 30,
                        color: context.colors.outlineSoft,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
