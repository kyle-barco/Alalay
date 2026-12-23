import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/theme.dart';
import '../../controllers/screen_reader_controller.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';
import 'readable_text.dart';
import 'status_bar_icons.dart';

/// Charcoal header with a curved edge: round back button, small title,
/// optional large heading and subtitle (PageHeader in the design refs).
///
/// [leading] replaces the back button (Lai's avatar); [caption] is a small
/// line under the title ("Nakahanda · Filipino").
///
/// Layout measured from the refs: 48 dp discs 18 dp from the top (inside a
/// 64 dp tap slot), a 30 dp heading, a 15 dp subtitle and the shared wave.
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
    this.rowLeading,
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

  /// Replaces the heading in the top row of a tab root (Profile's avatar and
  /// name), so it sits left of the speaker disc like Home's logo.
  final Widget? rowLeading;

  /// The 64 dp tap slot is 8 dp wider than the 48 dp disc on each side.
  static const double _slotInset =
      (AlalayTheme.minButtonHeight - AlalayTheme.headerBar) / 2;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = context.colors;
    // Decoration around the title: capped so the content below stays on screen.
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AlalayTheme.headerScaleMax);
    // Spacing grows with the text, so larger lines never crowd the wave.
    double grow(double space) => scaler.scale(space);
    final canBack = showBack && Navigator.of(context).canPop();
    final lead =
        leading ??
        (canBack
            ? HeaderDisc(
                icon: AlalayGlyph.chevronLeft,
                label: MaterialLocalizations.of(context).backButtonTooltip,
                onTap: () => Navigator.of(context).maybePop(),
              )
            : null);
    // The tap slot keeps 8 dp around the disc as the disc grows with the
    // text (HeaderDisc), so a disc never touches the title beside it.
    final slot = math.max(
      AlalayTheme.minButtonHeight,
      scaler.scale(AlalayTheme.headerBar) + _slotInset * 2,
    );
    // Discs sit 24 dp from the edge, so their 64 dp slots start at 16 and
    // text lines up with the disc edge.
    const outer = AlalayTheme.gutterWide - _slotInset;
    const textInset = _slotInset;
    // Tab roots (Library, Mga Gamit, Profile): the heading sits in the top
    // row, left of the speaker disc, like the logo on Home.
    final tabRoot =
        title.isEmpty &&
        lead == null &&
        (heading != null || rowLeading != null);
    final hasBody =
        heading != null || subtitle != null || footer != null || bottom != null;
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: Padding(
        padding: EdgeInsets.only(bottom: grow(AlalayTheme.underWave)),
        child: HeaderSurface(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              outer,
              AlalayTheme.headerTop - _slotInset,
              outer,
              // The wave's depth stays; the room above it grows with the text.
              AlalayTheme.headerCurve +
                  grow(
                    (hasBody || tabRoot
                            ? AlalayTheme.headerBottom
                            : AlalayTheme.headerBottomRow) -
                        AlalayTheme.headerCurve,
                  ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Tab roots (Library, Mga Gamit) have only the trailing disc.
                ConstrainedBox(
                  constraints: BoxConstraints(minHeight: slot),
                  child: Row(
                    children: [
                      if (tabRoot)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: textInset,
                              right: AlalayTheme.space8,
                            ),
                            child:
                                rowLeading ??
                                Text(
                                  heading!,
                                  style: text.displaySmall?.copyWith(
                                    color: AlalayTheme.onPrimary,
                                    height: 1.2,
                                  ),
                                ),
                          ),
                        )
                      else ...[
                        if (lead != null || centerTitle)
                          SizedBox(width: slot, height: slot, child: lead),
                        if (!centerTitle && lead == null)
                          const SizedBox(width: textInset),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: centerTitle
                                ? CrossAxisAlignment.center
                                : CrossAxisAlignment.start,
                            children: [
                              if (title.isNotEmpty)
                                Text(
                                  title,
                                  textAlign: centerTitle
                                      ? TextAlign.center
                                      : TextAlign.start,
                                  overflow: TextOverflow.ellipsis,
                                  style:
                                      (centerTitle
                                              ? text.titleMedium?.copyWith(
                                                  fontSize:
                                                      AlalayTheme.headerTitle,
                                                )
                                              : text.titleLarge)
                                          ?.copyWith(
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
                                      // Wraps rather than cutting the
                                      // status at large text sizes.
                                      child: Text(
                                        caption!,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: text.bodySmall?.copyWith(
                                          color: c.onDarkMuted,
                                          height: 1.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ],
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          minWidth: slot,
                          minHeight: slot,
                        ),
                        child: trailing,
                      ),
                    ],
                  ),
                ),
                if (bottom != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: textInset),
                    child: bottom,
                  ),
                if (heading != null && !tabRoot)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      textInset,
                      AlalayTheme.space12,
                      textInset,
                      0,
                    ),
                    child: Text(
                      heading!,
                      style: text.displaySmall?.copyWith(
                        color: AlalayTheme.onPrimary,
                        height: 1.2,
                      ),
                    ),
                  ),
                if (subtitle != null)
                  Padding(
                    // Under a tab root's row the 64 dp tap slot already leaves
                    // 8 dp below the discs.
                    padding: EdgeInsets.fromLTRB(
                      textInset,
                      tabRoot ? 0 : AlalayTheme.space4,
                      textInset,
                      0,
                    ),
                    child: ReadableText(
                      subtitle!,
                      style: text.bodyMedium?.copyWith(color: c.onDarkMuted),
                    ),
                  ),
                if (footer != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      textInset,
                      title.isEmpty ? AlalayTheme.space12 : AlalayTheme.space16,
                      textInset,
                      0,
                    ),
                    child: footer,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dark header fill with the shared bottom wave: a gradient in light,
/// flat grey with a thin edge line in dark. Respects the status bar and
/// turns its icons white.
class HeaderSurface extends StatelessWidget {
  const HeaderSurface({super.key, required this.child, this.minHeight = 0});

  final Widget child;
  final double minHeight;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return StatusBarIcons.onDark(
      child: CustomPaint(
        foregroundPainter: _WaveEdgePainter(c.headerEdge),
        child: ClipPath(
          clipper: const WaveClipper(),
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: minHeight),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [c.headerGradientStart, c.headerGradientEnd],
              ),
            ),
            child: SafeArea(bottom: false, child: child),
          ),
        ),
      ),
    );
  }
}

/// Round header button: outlined white on charcoal, or filled yellow when
/// [filled]. The tap area is the full 64 dp slot; the disc is 48 dp.
/// Without [onTap] it is decorative (Lai's avatar).
class HeaderDisc extends StatelessWidget {
  const HeaderDisc({
    super.key,
    this.icon = AlalayGlyph.stop,
    this.child,
    this.label,
    this.onTap,
    this.filled = false,
    this.light = false,
  });

  final AlalayGlyph icon;

  /// Replaces [icon] (Lai's speech-bubble mark).
  final Widget? child;
  final String? label;
  final VoidCallback? onTap;
  final bool filled;

  /// White disc with a dark icon, for the close button on dark screens.
  final bool light;

  @override
  Widget build(BuildContext context) {
    // The disc and its icon grow with the text size (up to 1.3x, so the
    // header still fits).
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AlalayTheme.headerScaleMax);
    final disc = Center(
      child: Container(
        width: scaler.scale(AlalayTheme.headerBar),
        height: scaler.scale(AlalayTheme.headerBar),
        alignment: Alignment.center,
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
                  width: 1,
                ),
        ),
        child:
            child ??
            AlalayIcon(
              icon,
              size: scaler.scale(AlalayTheme.headerGlyph),
              color: filled || light
                  ? AlalayTheme.onAccent
                  : AlalayTheme.onPrimary,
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

/// Top-right header speaker button: reads the current screen aloud from top
/// to bottom, card by card and line by line. Fills yellow while reading and
/// stops immediately when tapped again.
class ScreenReaderButton extends StatelessWidget {
  const ScreenReaderButton({super.key, required this.lines});

  /// Returns the screen's currently visible readable lines in display order.
  final List<String> Function() lines;

  @override
  Widget build(BuildContext context) {
    final reading = context.select<ScreenReaderController, bool>(
      (r) => r.isReading,
    );
    return HeaderDisc(
      icon: AlalayGlyph.volume,
      filled: reading,
      label: reading ? StringsFil.stopReadingScreen : StringsFil.readScreen,
      onTap: () => context.read<ScreenReaderController>().toggle(lines()),
    );
  }
}

/// Yellow icon disc and a heading, for the left of a tab root's top row
/// (Library, Mga Gamit, Profile). The disc and icon grow with the text size.
class HeaderIdentity extends StatelessWidget {
  const HeaderIdentity({
    super.key,
    required this.label,
    this.glyph,
    this.initials,
  }) : assert(glyph != null || initials != null);

  final String label;
  final AlalayGlyph? glyph;

  /// Shown instead of [glyph] when the senior's name is known.
  final String? initials;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context)
        .clamp(maxScaleFactor: AlalayTheme.headerScaleMax);
    final disc = scaler.scale(AlalayTheme.headerIdentity);
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        ExcludeSemantics(
          child: Container(
            width: disc,
            height: disc,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AlalayTheme.accent,
              shape: BoxShape.circle,
            ),
            child: initials != null
                ? Text(
                    initials!,
                    style: text.titleLarge?.copyWith(
                      color: AlalayTheme.onAccent,
                    ),
                  )
                : AlalayIcon(
                    glyph!,
                    size: scaler.scale(AlalayTheme.headerIdentityGlyph),
                    color: AlalayTheme.onAccent,
                  ),
          ),
        ),
        const SizedBox(width: AlalayTheme.space12),
        Expanded(
          child: Semantics(
            header: true,
            // One line, like the Home action titles: at the largest sizes the
            // heading shrinks to fit beside the discs instead of wrapping.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: ReadableText(
                label,
                maxLines: 1,
                style: text.headlineMedium?.copyWith(
                  color: AlalayTheme.onPrimary,
                  fontWeight: FontWeight.w400,
                  height: 1.2,
                ),
              ),
            ),
          ),
        ),
      ],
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

/// Cuts the refs' bottom wave out of the header so the page shows through.
///
/// Copied from the SVG path shared by every header (291.54 units wide):
/// from 15.9 dp above the bottom on the left, dipping to 31.8 dp, rising to
/// 2 dp and ending 23.9 dp above the bottom on the right.
class WaveClipper extends CustomClipper<Path> {
  const WaveClipper();

  static Path wave(Size size, {bool closed = true}) {
    final w = size.width;
    final h = size.height;
    final path = Path()..moveTo(0, h - 15.9);
    path
      ..cubicTo(
        0.1795 * w,
        h - 31.8,
        0.3282 * w,
        h - 31.8,
        0.5077 * w,
        h - 17.9,
      )
      ..cubicTo(0.6872 * w, h - 4.0, 0.8410 * w, h - 2.0, w, h - 23.9);
    if (closed) {
      path
        ..lineTo(w, 0)
        ..lineTo(0, 0)
        ..close();
    }
    return path;
  }

  @override
  Path getClip(Size size) => wave(size);

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _WaveEdgePainter extends CustomPainter {
  const _WaveEdgePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (color.a == 0) return;
    canvas.drawPath(
      WaveClipper.wave(size, closed: false),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = AlalayTheme.borderThin,
    );
  }

  @override
  bool shouldRepaint(_WaveEdgePainter old) => old.color != color;
}
