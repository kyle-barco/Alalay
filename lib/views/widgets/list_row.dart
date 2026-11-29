import 'package:flutter/material.dart';

import '../../config/theme.dart';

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

  final IconData icon;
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
            ? const Border(bottom: BorderSide(color: AlalayTheme.divider))
            : null,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: AlalayTheme.rowDisc,
              height: AlalayTheme.rowDisc,
              decoration: const BoxDecoration(
                color: AlalayTheme.divider,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: AlalayTheme.ink),
            ),
          ),
          const SizedBox(width: AlalayTheme.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleSmall),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: text.bodySmall?.copyWith(
                      color: AlalayTheme.inkMuted,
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
      PillTone.neutral => (AlalayTheme.card, AlalayTheme.inkMuted),
      PillTone.success => (AlalayTheme.successSoft, AlalayTheme.confirm),
      PillTone.danger => (AlalayTheme.dangerSoft, AlalayTheme.danger),
      PillTone.warning => (AlalayTheme.warningCard, AlalayTheme.warningInk),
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
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(color: fg),
      ),
    );
  }
}
