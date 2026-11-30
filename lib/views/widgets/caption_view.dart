import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'motion/press_scale.dart';
import '../../utils/strings_fil.dart';

/// Large caption of the last spoken reply, with "Ulitin" and "Mas mabagal"
/// pills (CC-01, CC-02). Drawn as Lai's chat bubble from the design refs:
/// a beige card, with a small "Binabasa nang malakas" line while speaking.
///
/// [onDark] draws it for the dark alert screens: large white text with no
/// card, and white outlined pills.
class CaptionView extends StatelessWidget {
  const CaptionView({
    super.key,
    required this.text,
    required this.onRepeat,
    required this.onSlower,
    this.speaking = false,
    this.onDark = false,
    this.compact = false,
  });

  final String text;
  final bool speaking;
  final VoidCallback onRepeat;
  final VoidCallback onSlower;
  final bool onDark;

  /// With [onDark]: a small dark pill with a speaker glyph and yellow text,
  /// like the camera hint in Scan-Light.png.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context).textTheme;
    final ink = onDark ? AlalayTheme.onPrimary : AlalayTheme.ink;
    final body = onDark && compact
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.space16,
              vertical: AlalayTheme.space12,
            ),
            decoration: BoxDecoration(
              color: AlalayTheme.cardDark,
              borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.volume_up_outlined,
                  size: 20,
                  color: AlalayTheme.accent,
                ),
                const SizedBox(width: AlalayTheme.space8),
                Flexible(
                  child: Text(
                    text,
                    style: theme.bodyLarge?.copyWith(color: AlalayTheme.accent),
                  ),
                ),
              ],
            ),
          )
        : onDark
        ? Text(
            text,
            textAlign: TextAlign.center,
            style: theme.headlineSmall?.copyWith(
              color: ink,
              fontWeight: FontWeight.w500,
            ),
          )
        : Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AlalayTheme.space16),
            decoration: BoxDecoration(
              color: AlalayTheme.card,
              // Yellow ring while speaking; the line below says it in words.
              border: Border.all(
                color: speaking ? AlalayTheme.accent : AlalayTheme.card,
                width: AlalayTheme.borderStrong,
              ),
              borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
            ),
            child: Text(text, style: theme.bodyLarge),
          );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: onDark
            ? CrossAxisAlignment.center
            : CrossAxisAlignment.start,
        children: [
          body,
          if (speaking) ...[
            const SizedBox(height: AlalayTheme.space8),
            _SpeakingChip(onDark: onDark),
          ],
          const SizedBox(height: AlalayTheme.space12),
          Wrap(
            alignment: onDark ? WrapAlignment.center : WrapAlignment.start,
            spacing: AlalayTheme.space8,
            runSpacing: AlalayTheme.space8,
            children: [
              PillButton(
                icon: Icons.sync,
                label: StringsFil.ulitin,
                onPressed: onRepeat,
                onDark: onDark,
              ),
              PillButton(
                icon: Icons.speed,
                label: StringsFil.masMabagal,
                onPressed: onSlower,
                onDark: onDark,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Binabasa nang malakas" with a sound-wave glyph.
class _SpeakingChip extends StatelessWidget {
  const _SpeakingChip({required this.onDark});

  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final ink = onDark ? AlalayTheme.onPrimary : AlalayTheme.ink;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlalayTheme.space12,
        vertical: AlalayTheme.space4,
      ),
      decoration: BoxDecoration(
        color: onDark ? AlalayTheme.outline : null,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.graphic_eq,
            size: 20,
            color: onDark ? AlalayTheme.accent : ink,
          ),
          const SizedBox(width: AlalayTheme.space8),
          Flexible(
            child: Text(
              onDark
                  ? StringsFil.sinasabiNangMalakas
                  : StringsFil.speakingAloud,
              style: Theme.of(context).textTheme.labelSmall
                  ?.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small outlined pill with an icon ("Ulitin", "Mas mabagal", "I-edit").
/// Drawn [AlalayTheme.pillHeight] tall as in the refs; Material pads the tap
/// area to 48 dp.
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.onDark = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, AlalayTheme.pillHeight),
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.space16,
            ),
            foregroundColor: onDark ? AlalayTheme.onPrimary : null,
            backgroundColor: onDark ? Colors.transparent : null,
            side: BorderSide(
              color: onDark ? AlalayTheme.onDarkMuted : AlalayTheme.outlineSoft,
              width: 1,
            ),
            textStyle: Theme.of(context).textTheme.labelMedium,
          ),
          onPressed: onPressed,
          icon: Icon(icon, size: 18),
          label: Text(label),
        ),
      ),
    );
  }
}
