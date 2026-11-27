import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Selectable option card from the design refs (SetupMeds, SetupPhone, Main):
/// beige with an empty circle; when [selected], yellow with an ink border and
/// a filled check, so the state never rests on colour alone.
class OptionTile extends StatelessWidget {
  const OptionTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AlalayTheme.radiusListCard);
    return Material(
      color: selected ? AlalayTheme.accent : AlalayTheme.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: selected ? AlalayTheme.ink : AlalayTheme.card,
          width: AlalayTheme.borderThin * 2,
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
                Expanded(child: child),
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
    );
  }
}
