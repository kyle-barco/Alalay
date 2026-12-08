import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import '../../controllers/spoken_reply_mixin.dart';
import 'alalay_icons.dart';

/// Large caption of the last spoken reply (CC-01), drawn as Lai's beige
/// card. The whole card is one button: [action] says what a tap does
/// (slower while speaking, stop while slower, again when done; CC-02), and
/// the corner icon and the hint line under the text say the same.
///
/// [floating] draws it raised, for Lai's floating message over a screen.
///
/// [onDark] draws it for the dark alert screens: large white text with no
/// card, and white outlined "Ulitin" and "Mas mabagal" pills.
class CaptionView extends StatelessWidget {
  const CaptionView({
    super.key,
    required this.text,
    this.speaking = false,
    this.action = CaptionAction.repeat,
    this.onTap,
    this.onRepeat,
    this.onSlower,
    this.onDark = false,
    this.compact = false,
    this.floating = false,
  }) : assert(!onDark || (onRepeat != null && onSlower != null));

  final String text;
  final bool speaking;
  final CaptionAction action;
  final VoidCallback? onTap;

  /// The pills of the [onDark] variant.
  final VoidCallback? onRepeat;
  final VoidCallback? onSlower;
  final bool onDark;

  /// With [onDark]: a small dark pill with a speaker glyph and yellow text,
  /// like the camera hint in Scan-Light.png.
  final bool compact;
  final bool floating;

  static AlalayGlyph glyphFor(CaptionAction a) => switch (a) {
    CaptionAction.slower => AlalayGlyph.gauge,
    CaptionAction.stop => AlalayGlyph.stop,
    CaptionAction.repeat => AlalayGlyph.refresh,
  };

  static String hintFor(CaptionAction a) => switch (a) {
    CaptionAction.slower => StringsFil.captionTapSlower,
    CaptionAction.stop => StringsFil.captionTapStop,
    CaptionAction.repeat => StringsFil.captionTapRepeat,
  };

  /// What a screen reader says the tap does ("Mas mabagal", CC-02).
  static String actionLabel(CaptionAction a) => switch (a) {
    CaptionAction.slower => StringsFil.masMabagal,
    CaptionAction.stop => StringsFil.huminto,
    CaptionAction.repeat => StringsFil.ulitin,
  };

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    if (onDark) return _dark(context);
    final theme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AlalayTheme.radiusListCard);
    final textRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: Text(text, style: theme.bodyLarge)),
        const SizedBox(width: AlalayTheme.space8),
        AlalayIcon(
          glyphFor(action),
          size: AlalayTheme.bubbleGlyph,
          color: context.colors.inkMuted,
        ),
      ],
    );
    final body = Padding(
      padding: const EdgeInsets.all(AlalayTheme.space16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Floating, the card has a height limit: long text scrolls.
          if (floating)
            Flexible(child: SingleChildScrollView(child: textRow))
          else
            textRow,
          const SizedBox(height: AlalayTheme.space8),
          Text(
            hintFor(action),
            style: theme.labelSmall?.copyWith(color: context.colors.inkMuted),
          ),
        ],
      ),
    );
    return Semantics(
      liveRegion: true,
      container: true,
      button: onTap != null,
      label: text,
      hint: actionLabel(action),
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: context.colors.card,
        elevation: floating ? AlalayTheme.elevationRaised * 4 : 0,
        shadowColor: context.colors.shadow,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          // Yellow ring while speaking; a floating message keeps a faint
          // yellow edge after, so it never blends into the screen.
          side: BorderSide(
            color: speaking
                ? AlalayTheme.accent
                : floating
                ? AlalayTheme.accent.withValues(
                    alpha: AlalayTheme.floatEdgeAlpha,
                  )
                : context.colors.card,
            width: AlalayTheme.borderStrong,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: body),
      ),
    );
  }

  Widget _dark(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    const ink = AlalayTheme.onPrimary;
    final body = compact
        ? Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.space16,
              vertical: AlalayTheme.space12,
            ),
            decoration: BoxDecoration(
              color: context.colors.cardDark,
              borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AlalayIcon(
                  AlalayGlyph.volume,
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
        : Text(
            text,
            textAlign: TextAlign.center,
            style: theme.headlineSmall?.copyWith(
              color: ink,
              fontWeight: FontWeight.w500,
            ),
          );
    return Semantics(
      liveRegion: true,
      container: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          body,
          if (speaking) ...[
            const SizedBox(height: AlalayTheme.space8),
            const _SpeakingChip(onDark: true),
          ],
          const SizedBox(height: AlalayTheme.space12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AlalayTheme.space8,
            runSpacing: AlalayTheme.space8,
            children: [
              PillButton(
                icon: AlalayGlyph.refresh,
                label: StringsFil.ulitin,
                onPressed: onRepeat,
                onDark: true,
              ),
              PillButton(
                icon: AlalayGlyph.gauge,
                label: StringsFil.masMabagal,
                onPressed: onSlower,
                onDark: true,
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
    final ink = onDark ? AlalayTheme.onPrimary : context.colors.ink;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlalayTheme.space12,
        vertical: AlalayTheme.space4,
      ),
      decoration: BoxDecoration(
        color: onDark ? context.colors.outline : null,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          AlalayIcon(
            AlalayGlyph.lai,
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

  final AlalayGlyph icon;
  final String label;
  final VoidCallback? onPressed;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AlalayTheme.pillHeight),
          padding: const EdgeInsets.symmetric(horizontal: AlalayTheme.space16),
          foregroundColor: onDark ? AlalayTheme.onPrimary : null,
          backgroundColor: onDark ? Colors.transparent : null,
          side: BorderSide(
            color: onDark
                ? context.colors.onDarkMuted
                : context.colors.outlineSoft,
            width: 1,
          ),
          textStyle: Theme.of(context).textTheme.labelMedium,
        ),
        onPressed: onPressed,
        icon: AlalayIcon(icon, size: 18),
        label: Text(label),
      ),
    );
  }
}
