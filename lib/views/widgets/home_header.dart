import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';
import 'alalay_logo.dart';
import 'page_header.dart';
import 'readable_text.dart';

/// Dark header of Home: logo, speaker disc, greeting, headline and the
/// shared wave (Home-Light / Home-Dark).
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key, required this.greeting, this.readLines});

  final String greeting;

  /// Returns Home's visible lines in top-to-bottom order for the speaker button.
  final List<String> Function()? readLines;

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
              SizedBox(
                height: AlalayTheme.headerBar,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const AlalayLogo(size: AlalayTheme.homeLogo),
                    if (readLines != null)
                      ScreenReaderButton(lines: readLines!)
                    else
                      const HeaderDisc(icon: AlalayGlyph.volume),
                  ],
                ),
              ),
              const SizedBox(height: AlalayTheme.space16),
              ReadableText(
                greeting,
                style: text.bodyLarge?.copyWith(
                  fontSize: AlalayTheme.greeting,
                  color: context.colors.onDarkMuted,
                ),
              ),
              const SizedBox(height: AlalayTheme.space4),
              ReadableText(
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
