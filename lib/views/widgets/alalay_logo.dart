import 'package:flutter/material.dart';

import '../../config/theme.dart';

/// The "ai" wordmark from the design refs: white letters, a yellow `i` stem
/// and an amber dot. [word] is what comes before the `i` ("a" on Home,
/// "alala" on the Setup start screen). Decorative, so it has no semantics.
class AlalayLogo extends StatelessWidget {
  const AlalayLogo({super.key, this.word = 'a', this.size = 52});

  final String word;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            word,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              fontSize: size,
              height: 1,
              fontWeight: FontWeight.w700,
              color: AlalayTheme.onPrimary,
            ),
          ),
          SizedBox(
            width: size * 0.3,
            height: size * 0.78,
            child: Stack(
              children: [
                Positioned(
                  left: size * 0.07,
                  bottom: size * 0.07,
                  width: size * 0.16,
                  height: size * 0.46,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AlalayTheme.accent,
                      borderRadius: BorderRadius.circular(size),
                    ),
                  ),
                ),
                Positioned(
                  left: size * 0.045,
                  top: 0,
                  width: size * 0.21,
                  height: size * 0.21,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AlalayTheme.logoDot,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
