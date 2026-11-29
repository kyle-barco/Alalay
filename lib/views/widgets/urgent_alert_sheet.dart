import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/reply_templates.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';

/// Large "Tawagan ang pamilya" and "911" buttons on a dark sheet (UrgentAsk
/// and FamAlert in the design refs). Each opens the phone's dialer with the
/// number filled in; the senior presses call. If no family number is saved,
/// that button is disabled with a caption saying where to add it.
class UrgentAlertSheet extends StatelessWidget {
  const UrgentAlertSheet({
    super.key,
    required this.hasFamilyPhone,
    required this.onCallFamily,
    required this.onCall911,
  });

  final bool hasFamilyPhone;
  final VoidCallback onCallFamily;
  final VoidCallback onCall911;

  static Future<void> show(
    BuildContext context, {
    required bool hasFamilyPhone,
    required VoidCallback onCallFamily,
    required VoidCallback onCall911,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colors.inkDark,
    builder: (_) => UrgentAlertSheet(
      hasFamilyPhone: hasFamilyPhone,
      onCallFamily: onCallFamily,
      onCall911: onCall911,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    const disc = AlalayTheme.iconDisc * 1.25;
    const gap = SizedBox(height: AlalayTheme.space12);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AlalayTheme.gutter,
          0,
          AlalayTheme.gutter,
          AlalayTheme.gutter,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: disc + AlalayTheme.space16,
                height: disc + AlalayTheme.space16,
                padding: const EdgeInsets.all(AlalayTheme.space8),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: context.colors.danger.withValues(alpha: 0.35),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: context.colors.danger,
                  ),
                  child: AlalayIcon(
                    AlalayGlyph.warning,
                    color: AlalayTheme.onPrimary,
                    size: 40,
                    semanticLabel: StringsFil.babala,
                  ),
                ),
              ),
            ),
            const SizedBox(height: AlalayTheme.space16),
            Text(
              ReplyTemplates.urgent,
              textAlign: TextAlign.center,
              style: text.titleLarge?.copyWith(
                color: AlalayTheme.onPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: AlalayTheme.space24),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(
                  AlalayTheme.minButtonHeight * 1.25,
                ),
                disabledBackgroundColor: context.colors.outline,
                disabledForegroundColor: context.colors.onDarkMuted,
              ),
              icon: const AlalayIcon(AlalayGlyph.phone),
              label: const Text(StringsFil.tawaganAngPamilya),
              onPressed: hasFamilyPhone ? onCallFamily : null,
            ),
            if (!hasFamilyPhone) ...[
              const SizedBox(height: AlalayTheme.space8),
              Text(
                StringsFil.noFamilyPhone,
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(
                  color: context.colors.onDarkMuted,
                ),
              ),
            ],
            gap,
            // 911 stays red: the one place a red fill carries urgency, and
            // the label says it too.
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: context.colors.danger,
                foregroundColor: AlalayTheme.onPrimary,
                minimumSize: const Size.fromHeight(
                  AlalayTheme.minButtonHeight * 1.25,
                ),
              ),
              icon: const AlalayIcon(AlalayGlyph.warning),
              label: const Text(StringsFil.tawag911),
              onPressed: onCall911,
            ),
            gap,
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: AlalayTheme.onPrimary,
                backgroundColor: Colors.transparent,
                side: BorderSide(
                  color: context.colors.onDarkMuted,
                  width: AlalayTheme.borderThin,
                ),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(StringsFil.isara),
            ),
          ],
        ),
      ),
    );
  }
}
