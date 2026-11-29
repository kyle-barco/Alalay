import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// Charcoal header with a curved cream edge: round back button, small
/// title, optional large heading and subtitle (PageHeader in the design refs).
///
/// [leading] replaces the back button (Lai's avatar); [caption] is a small
/// line under the title ("Nakahanda · Filipino").
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.heading,
    this.subtitle,
    this.trailing,
    this.leading,
    this.caption,
    this.captionDot = false,
    this.centerTitle = true,
    this.showBack = true,
    this.bottom,
    this.footer,
  });

  final String title;
  final String? heading;
  final String? subtitle;
  final Widget? trailing;
  final Widget? leading;
  final String? caption;

  /// Green status dot before [caption] ("Nakahanda · Filipino").
  final bool captionDot;
  final bool centerTitle;
  final bool showBack;

  /// Shown under the title row, e.g. the Setup progress segments.
  final Widget? bottom;

  /// Shown under the subtitle, e.g. the Library search field.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // Decoration around the title: capped so the content below stays on screen.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    final canBack = showBack && Navigator.of(context).canPop();
    final lead =
        leading ??
        (canBack
            ? HeaderDisc(
                icon: Icons.chevron_left,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
              )
            : null);
    const slot = AlalayTheme.minButtonHeight;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: ClipPath(
        clipper: const WaveClipper(),
        child: Container(
          width: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [
                AlalayTheme.headerGradientStart,
                AlalayTheme.headerGradientEnd,
              ],
            ),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.space8,
                AlalayTheme.space4,
                AlalayTheme.space8,
                AlalayTheme.headerCurve + AlalayTheme.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tab roots (Library, Mga Gamit) have no title row at all.
                  if (title.isEmpty && lead == null && trailing == null)
                    const SizedBox(height: AlalayTheme.minButtonHeight)
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: slot),
                      child: Row(
                        children: [
                          if (lead != null || centerTitle)
                            SizedBox(width: slot, height: slot, child: lead),
                          if (!centerTitle && lead == null)
                            const SizedBox(width: AlalayTheme.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: centerTitle
                                  ? CrossAxisAlignment.center
                                  : CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  textAlign: centerTitle
                                      ? TextAlign.center
                                      : TextAlign.start,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleSmall?.copyWith(
                                    color: AlalayTheme.onPrimary,
                                  ),
                                ),
                                if (caption != null)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (captionDot) ...[
                                        const _StatusDot(),
                                        const SizedBox(
                                          width: AlalayTheme.space4 + 2,
                                        ),
                                      ],
                                      Flexible(
                                        child: Text(
                                          caption!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: text.labelSmall?.copyWith(
                                            color: AlalayTheme.onDarkMuted,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          SizedBox(width: slot, height: slot, child: trailing),
                        ],
                      ),
                    ),
                  if (bottom != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AlalayTheme.space12,
                      ),
                      child: bottom,
                    ),
                  if (heading != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AlalayTheme.space12,
                        AlalayTheme.space8,
                        AlalayTheme.space12,
                        0,
                      ),
                      child: Text(
                        heading!,
                        style: text.headlineMedium?.copyWith(
                          color: AlalayTheme.onPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  if (subtitle != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AlalayTheme.space12,
                        AlalayTheme.space4,
                        AlalayTheme.space12,
                        0,
                      ),
                      child: Text(
                        subtitle!,
                        style: text.bodySmall?.copyWith(
                          color: AlalayTheme.onDarkMuted,
                        ),
                      ),
                    ),
                  if (footer != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AlalayTheme.space12,
                        AlalayTheme.space12,
                        AlalayTheme.space12,
                        0,
                      ),
                      child: footer,
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Round header button: outlined white on charcoal, or filled yellow when
/// [filled]. The tap area is the full 64 dp slot; the disc is smaller.
/// Without [onTap] it is decorative (Lai's avatar).
class HeaderDisc extends StatelessWidget {
  const HeaderDisc({
    super.key,
    this.icon = Icons.circle,
    this.child,
    this.label,
    this.onTap,
    this.filled = false,
    this.light = false,
  });

  final IconData icon;

  /// Replaces [icon] (Lai's speech-bubble mark).
  final Widget? child;
  final String? label;
  final VoidCallback? onTap;
  final bool filled;

  /// White disc with a dark icon, for the close button on dark screens.
  final bool light;

  @override
  Widget build(BuildContext context) {
    final disc = Center(
      child: Container(
        width: AlalayTheme.headerBar,
        height: AlalayTheme.headerBar,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled
              ? AlalayTheme.accent
              : light
              ? AlalayTheme.onPrimary
              : null,
          border: filled || light
              ? null
              : Border.all(
                  color: AlalayTheme.onPrimary.withValues(alpha: 0.4),
                  width: AlalayTheme.borderThin,
                ),
        ),
        child:
            child ??
            Icon(
              icon,
              size: 24,
              color: filled || light ? AlalayTheme.ink : AlalayTheme.onPrimary,
            ),
      ),
    );
    if (onTap == null) return ExcludeSemantics(child: disc);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkResponse(onTap: onTap, child: disc),
    );
  }
}

/// Small green "online" dot beside a header caption.
class _StatusDot extends StatelessWidget {
  const _StatusDot();

  @override
  Widget build(BuildContext context) => const ExcludeSemantics(
    child: SizedBox(
      width: 7,
      height: 7,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AlalayTheme.statusGreen,
          shape: BoxShape.circle,
        ),
      ),
    ),
  );
}

/// Cuts a soft curve out of the bottom edge so the page shows through.
class WaveClipper extends CustomClipper<Path> {
  const WaveClipper();

  @override
  Path getClip(Size size) {
    const c = AlalayTheme.headerCurve;
    final y = size.height - c;
    return Path()
      ..lineTo(0, y)
      ..cubicTo(
        size.width * 0.35,
        y - c * 0.8,
        size.width * 0.7,
        y + c * 0.9,
        size.width,
        y - c * 0.2,
      )
      ..lineTo(size.width, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
