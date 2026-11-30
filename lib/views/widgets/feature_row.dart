import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/press_scale.dart';

/// Full-width launcher row: icon disc, title, hint, a small status line and a
/// chevron. Yellow when [primary], beige otherwise (Features-Light.png).
class FeatureRow extends StatelessWidget {
  const FeatureRow({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.onPressed,
    this.extra,
    this.primary = false,
  });

  final String label;
  final String hint;

  /// Small semibold line under the hint ("2 pa ngayong araw").
  final String? extra;
  final IconData icon;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fill = primary ? AlalayTheme.accent : AlalayTheme.card;
    final radius = BorderRadius.circular(AlalayTheme.radiusAction);
    return Semantics(
      button: true,
      label: [label, hint, ?extra].join('. '),
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: fill,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: onPressed,
            child: Padding(
              padding: const EdgeInsets.all(AlalayTheme.space16),
              child: Row(
                children: [
                  Container(
                    width: AlalayTheme.discMd,
                    height: AlalayTheme.discMd,
                    decoration: BoxDecoration(
                      color: primary
                          ? AlalayTheme.inkDark
                          : AlalayTheme.surface,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 26,
                      color: primary ? AlalayTheme.accent : AlalayTheme.ink,
                    ),
                  ),
                  const SizedBox(width: AlalayTheme.space16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(label, style: text.titleLarge),
                        Text(hint, style: text.bodySmall),
                        if (extra != null)
                          Padding(
                            padding: const EdgeInsets.only(
                              top: AlalayTheme.space4,
                            ),
                            child: Text(
                              extra!,
                              style: text.labelSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AlalayTheme.ink),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
