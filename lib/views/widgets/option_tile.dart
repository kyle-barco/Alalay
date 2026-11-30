import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/press_scale.dart';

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
    return PressScale(
      child: Material(
        color: selected
            ? AlalayTheme.accent
            : outlined
            ? AlalayTheme.surface
            : AlalayTheme.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected
                ? AlalayTheme.ink
                : outlined
                ? AlalayTheme.outlineSoft
                : AlalayTheme.card,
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
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: AlalayTheme.space12),
                  selected
                      ? Container(
                          width: AlalayTheme.space24 + AlalayTheme.space4,
                          height: AlalayTheme.space24 + AlalayTheme.space4,
                          decoration: const BoxDecoration(
                            color: AlalayTheme.inkDark,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check,
                            size: 18,
                            color: AlalayTheme.accent,
                          ),
                        )
                      : const Icon(
                          Icons.circle_outlined,
                          size: 30,
                          color: AlalayTheme.outlineSoft,
                        ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
