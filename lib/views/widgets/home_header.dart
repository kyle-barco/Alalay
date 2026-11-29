import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_logo.dart';
import 'page_header.dart';

/// Dark gradient header of Home: logo, speaker disc, greeting, headline and
/// a curved cream edge.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.greeting});

  final String greeting;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    // The header is decoration around the greeting; capping its text keeps
    // the two main actions on screen at the largest size.
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: scaler),
      child: ClipPath(
        clipper: const WaveClipper(),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AlalayTheme.headerHeight,
          ),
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
                AlalayTheme.gutterWide,
                AlalayTheme.space20,
                AlalayTheme.gutterWide,
                AlalayTheme.headerCurve + AlalayTheme.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [AlalayLogo(), _SpeakerDisc()],
                  ),
                  const SizedBox(height: AlalayTheme.space16),
                  Text(
                    greeting,
                    style: text.bodyMedium?.copyWith(
                      color: AlalayTheme.onDarkMuted,
                    ),
                  ),
                  Text(
                    StringsFil.homeHeadline,
                    style: text.headlineMedium?.copyWith(
                      color: AlalayTheme.onPrimary,
                      fontWeight: FontWeight.w400,
                      height: 1.15,
                    ),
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

/// Outlined disc with a speaker glyph. Decorative: it shows that Lai speaks.
class _SpeakerDisc extends StatelessWidget {
  const _SpeakerDisc();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: AlalayTheme.discSm,
      height: AlalayTheme.discSm,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AlalayTheme.onPrimary.withValues(alpha: 0.4),
          width: AlalayTheme.borderThin,
        ),
      ),
      child: const Icon(
        Icons.volume_up_outlined,
        size: 22,
        color: AlalayTheme.onPrimary,
      ),
    ),
  );
}
