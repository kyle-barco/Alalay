import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';

/// "Pindutin para magsalita": the pinned speak button under a chat.
///
/// Light: a yellow pill with the mic on the left. Dark: a grey pill with a
/// yellow mic disc (Lai-Light / Lai-Dark). The text starts after the icon.
class MicBar extends StatelessWidget {
  const MicBar({super.key, required this.onPressed, this.label});

  /// Null while Lai is busy: the bar is shown but disabled.
  final VoidCallback? onPressed;

  /// Defaults to [StringsFil.pressToSpeak].
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final text = label ?? StringsFil.pressToSpeak;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: text,
      excludeSemantics: true,
      child: Material(
        color: c.accentSoft,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlalayTheme.minButtonHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlalayTheme.space8,
                vertical: AlalayTheme.space8,
              ),
              child: Row(
                children: [
                  Container(
                    width: AlalayTheme.headerBar,
                    height: AlalayTheme.headerBar,
                    alignment: Alignment.center,
                    decoration: dark
                        ? const BoxDecoration(
                            color: AlalayTheme.accent,
                            shape: BoxShape.circle,
                          )
                        : null,
                    child: const AlalayIcon(
                      AlalayGlyph.mic,
                      size: AlalayTheme.micGlyph,
                      color: AlalayTheme.onAccent,
                    ),
                  ),
                  const SizedBox(width: AlalayTheme.space12),
                  Expanded(
                    child: Text(
                      text,
                      style: Theme.of(context).textTheme.labelLarge
                          ?.copyWith(color: c.onAccentSoft),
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
