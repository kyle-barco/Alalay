import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/sanayin_controller.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/page_header.dart';

/// Sanayin (SA-01 to SA-08): the invitation, then up to three recall
/// questions with a spoken and captioned copy. Shows no score.
/// Layout follows PracticeStart, PracticeQ and PracticeDone in the refs.
class SanayinScreen extends StatefulWidget {
  const SanayinScreen({super.key});

  @override
  State<SanayinScreen> createState() => _SanayinScreenState();
}

class _SanayinScreenState extends State<SanayinScreen> {
  final TextEditingController _typed = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SanayinController>().start();
    });
  }

  @override
  void dispose() {
    _typed.dispose();
    super.dispose();
  }

  void _send(SanayinController c) {
    final text = _typed.text;
    _typed.clear();
    c.answer(text);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SanayinController>();
    final phase = c.phase;
    final asking =
        phase == SanayinPhase.asking || phase == SanayinPhase.listening;
    final invited = phase == SanayinPhase.invited;
    final caption = CaptionView(
      text: c.caption,
      speaking: c.isSpeaking,
      onRepeat: c.repeatCaption,
      onSlower: c.repeatSlower,
    );
    const gap = SizedBox(height: AlalayTheme.space12);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: StringsFil.sanayinTitle,
            subtitle: invited ? StringsFil.sanayinSubtitle : null,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AlalayTheme.gutter),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (invited || asking)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const LaiAvatar(),
                        const SizedBox(width: AlalayTheme.space8),
                        Expanded(child: caption),
                      ],
                    )
                  else ...[
                    _ResultDisc(done: phase == SanayinPhase.done),
                    const SizedBox(height: AlalayTheme.space20),
                    caption,
                  ],
                  if (asking) ...[
                    const SizedBox(height: AlalayTheme.space20),
                    OutlinedButton.icon(
                      onPressed: phase == SanayinPhase.listening
                          ? null
                          : c.listen,
                      icon: const Icon(Icons.mic_none),
                      label: Text(
                        phase == SanayinPhase.listening
                            ? StringsFil.nakikinig
                            : StringsFil.speakQuestion,
                      ),
                    ),
                    gap,
                    TextField(
                      controller: _typed,
                      decoration: const InputDecoration(
                        labelText: StringsFil.typeAnswer,
                      ),
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(c),
                    ),
                    gap,
                    ElevatedButton.icon(
                      onPressed: () => _send(c),
                      icon: const Icon(Icons.send),
                      label: const Text(StringsFil.sendAnswer),
                    ),
                  ],
                ],
              ),
            ),
          ),
          _BottomActions(
            children: [
              if (invited) ...[
                _Cta(
                  label: StringsFil.oo,
                  icon: Icons.play_arrow,
                  onPressed: c.accept,
                ),
                gap,
                _Cta(
                  label: StringsFil.mamayaNaLang,
                  icon: Icons.schedule,
                  outlined: true,
                  onPressed: c.later,
                ),
              ] else if (asking)
                _Cta(
                  label: StringsFil.hindiKoMaalala,
                  icon: Icons.help_outline,
                  outlined: true,
                  onPressed: c.dontRemember,
                )
              else if (phase == SanayinPhase.done)
                _Cta(
                  label: StringsFil.isara,
                  icon: Icons.home_outlined,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Big yellow disc above the feedback: a heart when done, a check otherwise.
class _ResultDisc extends StatelessWidget {
  const _ResultDisc({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) => Center(
    child: ExcludeSemantics(
      child: Container(
        width: AlalayTheme.iconDisc * 1.4,
        height: AlalayTheme.iconDisc * 1.4,
        decoration: const BoxDecoration(
          color: AlalayTheme.accent,
          shape: BoxShape.circle,
        ),
        child: Icon(
          done ? Icons.favorite_border : Icons.check,
          size: 44,
          color: AlalayTheme.ink,
        ),
      ),
    ),
  );
}

/// Pinned footer under a hairline; empty while Lai is thinking.
class _BottomActions extends StatelessWidget {
  const _BottomActions({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AlalayTheme.background,
        border: Border(top: BorderSide(color: AlalayTheme.card)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.all(AlalayTheme.space16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          ),
        ),
      ),
    );
  }
}

/// Full-width pill: yellow, or outlined on white when [outlined].
class _Cta extends StatelessWidget {
  const _Cta({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      style: outlined
          ? ElevatedButton.styleFrom(
              backgroundColor: AlalayTheme.surface,
              side: const BorderSide(
                color: AlalayTheme.ink,
                width: AlalayTheme.borderThin,
              ),
            )
          : null,
      onPressed: onPressed,
      icon: Icon(icon),
      label: FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
    );
  }
}
