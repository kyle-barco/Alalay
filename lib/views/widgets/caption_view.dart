import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// Large caption of the last spoken reply, with "Ulitin" and "Mas mabagal"
/// (CC-01, CC-02). Text uses the calibrated size through the app's
/// textScaler.
class CaptionView extends StatelessWidget {
  const CaptionView({
    super.key,
    required this.text,
    required this.onRepeat,
    required this.onSlower,
    this.speaking = false,
  });

  final String text;
  final bool speaking;
  final VoidCallback onRepeat;
  final VoidCallback onSlower;

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      container: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AlalayTheme.surface,
          border: Border.all(
            color: speaking ? AlalayTheme.primary : AlalayTheme.outline,
            width: speaking ? 4 : 2,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  speaking ? Icons.volume_up : Icons.chat_bubble_outline,
                  color: AlalayTheme.primary,
                  semanticLabel: speaking ? 'Nagsasalita' : null,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(text, style: theme.textTheme.titleMedium)),
              ],
            ),
            const SizedBox(height: 12),
            // One row so the caption stays compact at large text sizes.
            Row(
              children: [
                Expanded(
                  child: _SmallButton(
                    icon: Icons.replay,
                    label: StringsFil.ulitin,
                    onPressed: onRepeat,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _SmallButton(
                    icon: Icons.slow_motion_video,
                    label: StringsFil.masMabagal,
                    onPressed: onSlower,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallButton extends StatelessWidget {
  const _SmallButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, AlalayTheme.minButtonHeight),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        ),
        onPressed: onPressed,
        // Shrinks to fit instead of clipping when text is very large.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [Icon(icon), const SizedBox(width: 6), Text(label)],
          ),
        ),
      ),
    );
  }
}
