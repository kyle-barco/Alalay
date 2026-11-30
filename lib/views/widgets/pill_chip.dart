import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/motion.dart';
import 'motion/press_scale.dart';

/// Selectable chip from the design refs (Library filters, MedEdit purposes,
/// MemoryEdit "Uri"): white with a soft border; yellow with an ink border
/// when [selected]. The tap area is at least 48 dp tall.
class PillChip extends StatelessWidget {
  const PillChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: AnimatedContainer(
                duration: Motion.duration(context),
                curve: AlalayTheme.motionCurve,
                padding: const EdgeInsets.symmetric(
                  horizontal: AlalayTheme.space16,
                  vertical: AlalayTheme.space8,
                ),
                decoration: ShapeDecoration(
                  color: selected ? AlalayTheme.accent : AlalayTheme.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: selected
                          ? AlalayTheme.ink
                          : AlalayTheme.outlineSoft,
                      width: selected ? AlalayTheme.borderThin : 1,
                    ),
                  ),
                ),
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
