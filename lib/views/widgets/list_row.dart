import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';
import 'readable_text.dart';

/// Flat list row from the design refs (Library, Profile, Kasaysayan, Paalala):
/// a soft icon disc, title, subtitle, an optional trailing widget (a
/// [TagPill] or chevron) and a hairline divider under it.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.divider = true,
    this.semanticLabel,
  });

  final AlalayGlyph icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool divider;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final content = Container(
      constraints: const BoxConstraints(minHeight: AlalayTheme.rowHeight),
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space12),
      decoration: BoxDecoration(
        border: divider
            ? Border(bottom: BorderSide(color: context.colors.divider))
            : null,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: AlalayTheme.rowDisc,
              height: AlalayTheme.rowDisc,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: context.colors.card,
                shape: BoxShape.circle,
              ),
              child: AlalayIcon(
                icon,
                size: AlalayTheme.listGlyph,
                color: context.colors.ink,
              ),
            ),
          ),
          const SizedBox(width: AlalayTheme.space12 + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReadableText(title, style: text.titleSmall),
                if (subtitle != null)
                  ReadableText(
                    subtitle!,
                    style: text.bodyMedium?.copyWith(
                      color: context.colors.inkMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AlalayTheme.space8),
            trailing!,
          ],
        ],
      ),
    );
    final row = onTap == null ? content : InkWell(onTap: onTap, child: content);
    return Semantics(
      container: true,
      button: onTap != null,
      label: semanticLabel ?? [title, ?subtitle].join('. '),
      excludeSemantics: true,
      child: row,
    );
  }
}

/// How a [TagPill] reads: the text always says it too, so colour is never
/// the only sign.
enum PillTone { neutral, success, danger, warning }

/// Small status or category pill ("Gamit", "Oo · 8:05", "Hindi nasagot").
class TagPill extends StatelessWidget {
  const TagPill({super.key, required this.label, this.tone = PillTone.neutral});

  final String label;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (tone) {
      PillTone.neutral => (context.colors.card, context.colors.inkMuted),
      PillTone.success => (context.colors.successSoft, context.colors.confirm),
      PillTone.danger => (context.colors.dangerSoft, context.colors.danger),
      PillTone.warning => (
        context.colors.warningCard,
        context.colors.warningInk,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AlalayTheme.space12 - 2,
        vertical: AlalayTheme.space4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusPill),
      ),
      child: ReadableText(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}
