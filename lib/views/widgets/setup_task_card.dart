import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';
import 'readable_text.dart';

/// The Home "Ihanda ang AlalAi" card: one setup task at a time, with a
/// full-width Simulan and a quieter Mamaya na under it (stacked, so both
/// labels stay full size at every text scale). Beige like [ListCard], with a
/// yellow edge so it reads as something to do, not something to read.
class SetupTaskCard extends StatelessWidget {
  const SetupTaskCard({
    super.key,
    required this.label,
    required this.icon,
    required this.headline,
    required this.sub,
    required this.startLabel,
    required this.laterLabel,
    required this.onStart,
    required this.onLater,
  });

  /// "Ihanda ang AlalAi · 1 sa 4".
  final String label;
  final AlalayGlyph icon;
  final String headline;
  final String sub;
  final String startLabel;
  final String laterLabel;
  final VoidCallback onStart;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: Container(
        padding: const EdgeInsets.all(AlalayTheme.space16),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
          border: Border.all(
            color: AlalayTheme.accent,
            width: AlalayTheme.taskCardEdge,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: ReadableText(
                label,
                style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: AlalayTheme.discSm,
                    height: AlalayTheme.discSm,
                    decoration: BoxDecoration(
                      color: context.colors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: AlalayIcon(
                      icon,
                      size: AlalayTheme.listGlyph,
                      color: context.colors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: AlalayTheme.space12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ReadableText(headline, style: text.titleMedium),
                      ReadableText(
                        sub,
                        style: text.bodyMedium?.copyWith(
                          fontSize: AlalayTheme.listSub,
                          color: context.colors.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AlalayTheme.space12),
            Semantics(
              button: true,
              label: '$startLabel: $headline',
              excludeSemantics: true,
              child: ElevatedButton(
                onPressed: onStart,
                child: ReadableText(
                  startLabel,
                  textAlign: TextAlign.center,
                  onAccentSurface: true,
                ),
              ),
            ),
            const SizedBox(height: AlalayTheme.space8),
            Semantics(
              button: true,
              label: laterLabel,
              excludeSemantics: true,
              child: TextButton(
                onPressed: onLater,
                child: ReadableText(laterLabel, textAlign: TextAlign.center),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
