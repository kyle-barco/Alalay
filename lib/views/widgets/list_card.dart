import 'package:flutter/material.dart';

import '../../config/theme.dart';
import 'alalay_icons.dart';
import 'readable_text.dart';

/// Beige list card from the design refs (Home, Features): white icon disc,
/// small title, medium headline, optional subtitle and a trailing widget
/// (chevron or [SmallPill]). Pass [onTap] to make the whole card a button.
class ListCard extends StatelessWidget {
  const ListCard({
    super.key,
    required this.icon,
    this.title,
    required this.headline,
    this.sub,
    this.trailing,
    this.onTap,
  });

  final AlalayGlyph icon;
  final String? title;
  final String headline;
  final String? sub;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AlalayTheme.radiusListCard);
    final body = Padding(
      padding: const EdgeInsets.all(AlalayTheme.space16),
      child: Row(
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
          const SizedBox(width: AlalayTheme.space12 + 1),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title != null)
                  ReadableText(
                    title!,
                    style: text.bodySmall?.copyWith(
                      color: context.colors.inkMuted,
                    ),
                  ),
                ReadableText(headline, style: text.titleMedium),
                if (sub != null)
                  ReadableText(
                    sub!,
                    style: text.bodyMedium?.copyWith(
                      fontSize: AlalayTheme.listSub,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: Material(
        color: context.colors.card,
        borderRadius: radius,
        child: onTap == null
            ? body
            : InkWell(borderRadius: radius, onTap: onTap, child: body),
      ),
    );
  }
}

/// Small yellow pill ("Simulan"). The visual height follows the references;
/// the tap area stays at least 48 dp.
class SmallPill extends StatelessWidget {
  const SmallPill({super.key, required this.label, required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: AlalayTheme.accent,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlalayTheme.pillHeight,
              minWidth: 98,
            ),
            child: Center(
              widthFactor: 1,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlalayTheme.space20,
                ),
                child: ReadableText(
                  label,
                  onAccentSurface: true,
                  style: Theme.of(context).textTheme.labelMedium
                      ?.copyWith(color: AlalayTheme.onAccent),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
