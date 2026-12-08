import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';
import 'alalay_icons.dart';

/// The small card shown while Lai listens (CH-01, CH-02): a dimmed screen,
/// a pulsing yellow mic, "Nakikinig po...", the words heard so far, and
/// Tapos na / Kanselahin. A tap on the dim area cancels; a drag up on the
/// card opens the Lai chat page.
class ListeningCard extends StatelessWidget {
  const ListeningCard({
    super.key,
    required this.heard,
    required this.onDone,
    required this.onCancel,
    required this.onOpenChat,
  });

  final String heard;
  final VoidCallback onDone;
  final VoidCallback onCancel;
  final VoidCallback onOpenChat;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final text = Theme.of(context).textTheme;
    return Stack(
      children: [
        Positioned.fill(
          child: Semantics(
            button: true,
            label: StringsFil.kanselahin,
            child: GestureDetector(
              onTap: onCancel,
              child: const ColoredBox(color: AlalayTheme.scrim),
            ),
          ),
        ),
        Center(
          child: GestureDetector(
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -AlalayTheme.bubbleDragVelocity) {
                onOpenChat();
              }
            },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: size.width * AlalayTheme.listeningWidth,
                maxHeight: size.height * AlalayTheme.listeningMaxHeight,
              ),
              child: Material(
                color: context.colors.card,
                elevation: AlalayTheme.elevationRaised * 4,
                shadowColor: context.colors.shadow,
                borderRadius: BorderRadius.circular(AlalayTheme.radiusSheet),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AlalayTheme.gutterWide),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(child: _PulsingMic()),
                      const SizedBox(height: AlalayTheme.space16),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          StringsFil.nakikinig,
                          textAlign: TextAlign.center,
                          style: text.titleLarge,
                        ),
                      ),
                      if (heard.isNotEmpty) ...[
                        const SizedBox(height: AlalayTheme.space12),
                        Text(
                          StringsFil.narinigKoPo,
                          textAlign: TextAlign.center,
                          style: text.labelSmall?.copyWith(
                            color: context.colors.inkMuted,
                          ),
                        ),
                        const SizedBox(height: AlalayTheme.space4),
                        Text(
                          '“$heard”',
                          textAlign: TextAlign.center,
                          style: text.titleMedium,
                        ),
                      ],
                      const SizedBox(height: AlalayTheme.space8),
                      Text(
                        StringsFil.stopsWhenQuiet,
                        textAlign: TextAlign.center,
                        style: text.bodySmall?.copyWith(
                          color: context.colors.inkMuted,
                        ),
                      ),
                      const SizedBox(height: AlalayTheme.space20),
                      ElevatedButton(
                        onPressed: onDone,
                        child: const Text(StringsFil.taposNa),
                      ),
                      const SizedBox(height: AlalayTheme.space8),
                      OutlinedButton(
                        onPressed: onCancel,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AlalayTheme.minButtonHeight,
                          ),
                        ),
                        child: const Text(StringsFil.kanselahin),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The yellow mic disc, breathing gently while Lai listens (still when the
/// phone asks for less motion).
class _PulsingMic extends StatefulWidget {
  const _PulsingMic();

  @override
  State<_PulsingMic> createState() => _PulsingMicState();
}

class _PulsingMicState extends State<_PulsingMic>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: AlalayTheme.motionSlow * 3,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const mic = AlalayTheme.listenMic;
    return ExcludeSemantics(
      child: ScaleTransition(
        scale: Tween<double>(
          begin: 1,
          end: 1.12,
        ).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeInOut)),
        child: Container(
          width: mic,
          height: mic,
          decoration: const BoxDecoration(
            color: AlalayTheme.accent,
            shape: BoxShape.circle,
          ),
          child: const AlalayIcon(
            AlalayGlyph.mic,
            size: AlalayTheme.micGlyph,
            color: AlalayTheme.onAccent,
          ),
        ),
      ),
    );
  }
}
