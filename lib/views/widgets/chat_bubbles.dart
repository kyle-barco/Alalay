import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import '../../controllers/spoken_reply_mixin.dart';
import 'caption_view.dart';
import 'lai_icon.dart';
import 'alalay_icons.dart';

/// What the senior said, as a yellow bubble on the right (Lai, BasahinAsk).
/// [time] is the small clock line under it.
class UserBubble extends StatelessWidget {
  const UserBubble({super.key, required this.text, this.time});

  final String text;
  final String? time;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.centerRight,
      child: Padding(
        padding: const EdgeInsets.only(left: AlalayTheme.gutterWide * 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AlalayTheme.space16,
                vertical: AlalayTheme.space12,
              ),
              // Yellow in light, grey in dark (LaiAsk-Dark).
              decoration: BoxDecoration(
                color: context.colors.accentSoft,
                borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
              ),
              child: Semantics(
                label: StringsFil.narinigKoPo,
                child: Text(
                  text,
                  style: theme.bodyLarge?.copyWith(
                    color: context.colors.onAccentSoft,
                  ),
                ),
              ),
            ),
            if (time != null)
              Padding(
                padding: const EdgeInsets.only(
                  top: AlalayTheme.space4,
                  right: AlalayTheme.space4,
                ),
                child: Text(
                  time!,
                  style: theme.bodySmall?.copyWith(
                    color: context.colors.inkMuted,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Lai's reply: the yellow avatar and a beige bubble. [below] holds the
/// extras that hang under the bubble (notes, saved card, retry).
///
/// With [onTap] (her newest reply) the bubble works like the floating
/// message: a tap goes slower, then stops, then repeats (CC-02), with a
/// corner icon and a one-line hint, and a yellow ring while she speaks.
/// [notice] marks something she said on another screen ("Abiso").
class LaiBubble extends StatelessWidget {
  const LaiBubble({
    super.key,
    required this.text,
    this.below = const [],
    this.notice = false,
    this.action,
    this.speaking = false,
    this.onTap,
  });

  final String text;
  final List<Widget> below;
  final bool notice;
  final CaptionAction? action;
  final bool speaking;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final colors = context.colors;
    final radius = BorderRadius.circular(AlalayTheme.radiusListCard);
    final act = action;
    final tappable = onTap != null && act != null;
    final body = Padding(
      padding: const EdgeInsets.all(AlalayTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (notice)
            Padding(
              padding: const EdgeInsets.only(bottom: AlalayTheme.space8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AlalayIcon(
                    AlalayGlyph.bell,
                    size: AlalayTheme.bubbleGlyph,
                    color: colors.inkMuted,
                  ),
                  const SizedBox(width: AlalayTheme.space4),
                  Text(
                    StringsFil.abiso,
                    style: theme.labelSmall?.copyWith(color: colors.inkMuted),
                  ),
                ],
              ),
            ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  text,
                  style: theme.bodyLarge?.copyWith(
                    fontSize: AlalayTheme.laiBubbleText,
                  ),
                ),
              ),
              if (tappable) ...[
                const SizedBox(width: AlalayTheme.space8),
                AlalayIcon(
                  CaptionView.glyphFor(act),
                  size: AlalayTheme.bubbleGlyph,
                  color: colors.inkMuted,
                ),
              ],
            ],
          ),
          if (tappable)
            Padding(
              padding: const EdgeInsets.only(top: AlalayTheme.space8),
              child: Text(
                CaptionView.hintFor(act),
                style: theme.labelSmall?.copyWith(color: colors.inkMuted),
              ),
            ),
        ],
      ),
    );
    final bubble = Material(
      color: colors.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: speaking && tappable ? AlalayTheme.accent : colors.card,
          width: AlalayTheme.borderStrong,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: tappable ? InkWell(onTap: onTap, child: body) : body,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LaiAvatar(),
        const SizedBox(width: AlalayTheme.space8 + 2),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                liveRegion: true,
                button: tappable,
                label: notice ? '${StringsFil.abiso}. $text' : text,
                hint: tappable ? CaptionView.actionLabel(act) : null,
                onTap: tappable ? onTap : null,
                excludeSemantics: true,
                child: SizedBox(width: double.infinity, child: bubble),
              ),
              for (final w in below) ...[
                const SizedBox(height: AlalayTheme.space12),
                w,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Small yellow disc beside Lai's replies. Decorative.
class LaiAvatar extends StatelessWidget {
  const LaiAvatar({super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: AlalayTheme.avatar,
      height: AlalayTheme.avatar,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AlalayTheme.accent,
          shape: BoxShape.circle,
        ),
        child: const Center(
          child: LaiIcon(size: 22, color: AlalayTheme.onAccent),
        ),
      ),
    ),
  );
}

/// Centred time pill at the top of a chat ("Ngayon, 8:15 AM").
class DatePill extends StatelessWidget {
  const DatePill({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AlalayTheme.space12,
          vertical: AlalayTheme.space4,
        ),
        decoration: BoxDecoration(
          color: context.colors.card,
          borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: context.colors.inkMuted),
        ),
      ),
    );
  }
}

/// Beige note with an icon under a reply: "Hindi ako nagbibigay ng
/// diagnosis..." (LaiGuard).
class NoteBox extends StatelessWidget {
  const NoteBox({
    super.key,
    required this.icon,
    required this.text,
    this.color,
    this.textColor,
  });

  final AlalayGlyph icon;
  final String text;

  /// Defaults to the theme's card colour.
  final Color? color;

  /// Defaults to the theme's guard ink.
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? context.colors.card;
    final ink = textColor ?? context.colors.guardInk;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AlalayTheme.space12),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AlalayIcon(icon, size: 18, color: ink),
          const SizedBox(width: AlalayTheme.space8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// White card with a soft border and a green check: what was just saved
/// (LaiSaved).
class SavedCard extends StatelessWidget {
  const SavedCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final AlalayGlyph icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    return Semantics(
      container: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AlalayTheme.space12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          border: Border.all(color: context.colors.outlineSoft),
          borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: context.colors.divider,
                shape: BoxShape.circle,
              ),
              child: AlalayIcon(icon, size: 18, color: context.colors.ink),
            ),
            const SizedBox(width: AlalayTheme.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: theme.labelMedium),
                  Text(
                    subtitle,
                    style: theme.labelSmall?.copyWith(
                      color: context.colors.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            AlalayIcon(
              AlalayGlyph.check,
              size: 20,
              color: context.colors.confirm,
            ),
          ],
        ),
      ),
    );
  }
}
