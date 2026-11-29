import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';
import 'alalay_logo.dart';
import 'page_header.dart';

/// Dark header of Home: logo, speaker disc, greeting, headline and the
/// shared wave (Home-Light / Home-Dark).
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
      child: HeaderSurface(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AlalayTheme.gutterWide,
            AlalayTheme.headerTop,
            AlalayTheme.gutterWide,
            AlalayTheme.homeHeaderBottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(
                height: AlalayTheme.headerBar,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    AlalayLogo(size: AlalayTheme.homeLogo),
                    _SpeakerDisc(),
                  ],
                ),
              ),
              const SizedBox(height: AlalayTheme.space16),
              Text(
                greeting,
                style: text.bodyLarge?.copyWith(
                  fontSize: AlalayTheme.greeting,
                  color: context.colors.onDarkMuted,
                ),
              ),
              const SizedBox(height: AlalayTheme.space4),
              Text(
                StringsFil.homeHeadline,
                style: text.displaySmall?.copyWith(
                  color: AlalayTheme.onPrimary,
                  height: 1.2,
                ),
              ),
            ],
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
  Widget build(BuildContext context) =>
      const HeaderDisc(icon: AlalayGlyph.volume);
}
