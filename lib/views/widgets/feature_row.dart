import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';
import 'readable_text.dart';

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
  final AlalayGlyph icon;
  final VoidCallback onPressed;
  final bool primary;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final fill = primary ? AlalayTheme.accent : c.card;
    final ink = primary ? AlalayTheme.onAccent : c.ink;
    final radius = BorderRadius.circular(AlalayTheme.radiusAction);
    return Semantics(
      button: true,
      label: [label, hint, ?extra].join('. '),
      excludeSemantics: true,
      child: Material(
        color: fill,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.featurePad,
              AlalayTheme.featurePad,
              AlalayTheme.space16,
              AlalayTheme.featurePad,
            ),
            child: Row(
              children: [
                Container(
                  width: AlalayTheme.featureDisc,
                  height: AlalayTheme.featureDisc,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: primary ? AlalayTheme.discOnAccent : c.surface,
                    shape: BoxShape.circle,
                  ),
                  child: AlalayIcon(
                    icon,
                    size: AlalayTheme.featureGlyph,
                    strokeWidth: 1.8,
                    color: primary ? AlalayTheme.accent : c.ink,
                  ),
                ),
                const SizedBox(width: AlalayTheme.space16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReadableText(
                        label,
                        onAccentSurface: primary,
                        style: text.headlineSmall?.copyWith(color: ink),
                      ),
                      const SizedBox(height: AlalayTheme.space4),
                      ReadableText(
                        hint,
                        onAccentSurface: primary,
                        style: text.bodyMedium?.copyWith(
                          color: ink,
                          height: 1.35,
                        ),
                      ),
                      if (extra != null)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: AlalayTheme.space8,
                          ),
                          child: ReadableText(
                            extra!,
                            onAccentSurface: primary,
                            style: text.bodySmall?.copyWith(
                              color: ink,
                              fontSize: AlalayTheme.featureExtra,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AlalayTheme.space8),
                AlalayIcon(
                  AlalayGlyph.chevronRight,
                  size: AlalayTheme.chevron,
                  strokeWidth: 2,
                  color: ink,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
