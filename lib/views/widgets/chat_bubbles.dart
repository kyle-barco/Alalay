import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'lai_icon.dart';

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
              decoration: BoxDecoration(
                color: AlalayTheme.accent,
                borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
              ),
              child: Semantics(
                label: StringsFil.narinigKoPo,
                child: Text(text, style: theme.bodyLarge),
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
                  style: theme.labelSmall?.copyWith(
                    color: AlalayTheme.inkMuted,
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
/// extras that hang under the bubble (Ulitin pills, notes, saved card).
class LaiBubble extends StatelessWidget {
  const LaiBubble({super.key, required this.text, this.below = const []});

  final String text;
  final List<Widget> below;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const LaiAvatar(),
        const SizedBox(width: AlalayTheme.space8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AlalayTheme.space16),
                decoration: BoxDecoration(
                  color: AlalayTheme.card,
                  borderRadius: BorderRadius.circular(
                    AlalayTheme.radiusListCard,
                  ),
                ),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    text,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ),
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
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      width: AlalayTheme.avatar,
      height: AlalayTheme.avatar,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AlalayTheme.accent,
          shape: BoxShape.circle,
        ),
        child: Center(child: LaiIcon(size: 22, color: AlalayTheme.ink)),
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
          color: AlalayTheme.card,
          borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: AlalayTheme.inkMuted),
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
    this.color = AlalayTheme.card,
    this.textColor = AlalayTheme.guardInk,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AlalayTheme.space12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: textColor),
          const SizedBox(width: AlalayTheme.space8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: textColor),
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

  final IconData icon;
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
          color: AlalayTheme.surface,
          border: Border.all(color: AlalayTheme.outlineSoft),
          borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: const BoxDecoration(
                color: AlalayTheme.divider,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 18, color: AlalayTheme.ink),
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
                      color: AlalayTheme.inkMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.check, size: 20, color: AlalayTheme.confirm),
          ],
        ),
      ),
    );
  }
}
