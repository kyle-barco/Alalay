import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'page_header.dart';

/// Dark gradient header of Home: greeting, headline and a curved cream edge.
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
                AlalayTheme.space12,
                AlalayTheme.gutterWide,
                AlalayTheme.headerCurve + AlalayTheme.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [_Logo(), _SpeakerDisc()],
                  ),
                  const SizedBox(height: AlalayTheme.space12),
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

/// App mark: a dark-on-yellow disc. Decorative.
class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: AlalayTheme.iconDisc * 0.75,
      height: AlalayTheme.iconDisc * 0.75,
      decoration: const BoxDecoration(
        color: AlalayTheme.onPrimary,
        shape: BoxShape.circle,
      ),
      child: const Icon(
        Icons.favorite_outline,
        size: 24,
        color: AlalayTheme.ink,
      ),
    ),
  );
}

/// Outlined disc with a speaker glyph. Decorative: it shows that Lai speaks.
class _SpeakerDisc extends StatelessWidget {
  const _SpeakerDisc();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Container(
      width: AlalayTheme.iconDisc * 0.7,
      height: AlalayTheme.iconDisc * 0.7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: AlalayTheme.onPrimary.withValues(alpha: 0.4),
          width: AlalayTheme.borderThin,
        ),
      ),
      child: const Icon(
        Icons.volume_up_outlined,
        size: 24,
        color: AlalayTheme.onPrimary,
      ),
    ),
  );
}
