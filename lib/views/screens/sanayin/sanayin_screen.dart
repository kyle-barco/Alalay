import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/sanayin_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../models/practice_item.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/list_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/page_header.dart';
import '../../widgets/motion/motion.dart';
import '../../widgets/motion/phase_switcher.dart';
import '../../widgets/motion/success_check.dart';

/// Sanayin (SA-01 to SA-08): the invitation, then up to three recall
/// questions with a spoken and captioned copy. Shows no score.
/// Layout follows PracticeStart, PracticeQ, PracticeRight/Miss and
/// PracticeDone in the refs.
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
    final name = context.select<SettingsController, String?>(
      (s) => s.settings.seniorName,
    );
    final phase = c.phase;
    final asking =
        phase == SanayinPhase.asking || phase == SanayinPhase.listening;
    final invited = phase == SanayinPhase.invited;
    final feedback = phase == SanayinPhase.feedback;
    final done = phase == SanayinPhase.done;
    final text = Theme.of(context).textTheme;
    final caption = CaptionView(
      text: c.caption,
      speaking: c.isSpeaking,
      onRepeat: c.repeatCaption,
      onSlower: c.repeatSlower,
    );
    const gap = SizedBox(height: AlalayTheme.space12);
    final inSession = asking || feedback;
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: StringsFil.sanayinTitle,
            heading: invited ? StringsFil.practiceHeading : null,
            subtitle: invited && c.questionTotal > 0
                ? StringsFil.practiceIntro(c.questionTotal, c.estimatedMinutes)
                : null,
            caption: inSession
                ? StringsFil.questionOf(c.questionNumber, c.questionTotal)
                : done
                ? StringsFil.taposNa
                : null,
            bottom: inSession || done
                ? _Dots(
                    total: c.questionTotal,
                    current: done ? c.questionTotal : c.questionNumber,
                  )
                : null,
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AlalayTheme.gutterWide),
              child: PhaseSwitcher(
                child: Column(
                  key: ValueKey(invited ? 0 : (asking ? 1 : 2)),
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (invited) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LaiAvatar(),
                          const SizedBox(width: AlalayTheme.space8),
                          Expanded(child: caption),
                        ],
                      ),
                      const SizedBox(height: AlalayTheme.space20),
                      Text(
                        StringsFil.practiceListTitle,
                        style: text.titleSmall,
                      ),
                      for (final (i, source) in c.queuedSources.indexed)
                        ListRow(
                          icon: _iconFor(source),
                          title: StringsFil.practiceTopic(source).$1,
                          subtitle: StringsFil.practiceTopic(source).$2,
                          divider: i < c.queuedSources.length - 1,
                        ),
                    ] else if (asking) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const LaiAvatar(),
                          const SizedBox(width: AlalayTheme.space8),
                          Expanded(child: caption),
                        ],
                      ),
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
                    ] else ...[
                      _ResultDisc(
                        kind: done
                            ? _Result.done
                            : c.lastCorrect == false
                            ? _Result.miss
                            : _Result.right,
                      ),
                      const SizedBox(height: AlalayTheme.space16),
                      if (done)
                        Text(
                          StringsFil.practiceThanks(name ?? ''),
                          textAlign: TextAlign.center,
                          style: text.headlineSmall,
                        )
                      else
                        Text(
                          c.lastCorrect == false
                              ? StringsFil.practiceMissTitle
                              : StringsFil.practiceRightTitle,
                          textAlign: TextAlign.center,
                          style: text.headlineSmall,
                        ),
                      const SizedBox(height: AlalayTheme.space12),
                      caption,
                      if (done && c.questionTotal > 0) ...[
                        const SizedBox(height: AlalayTheme.space20),
                        ListCard(
                          icon: Icons.schedule,
                          title: StringsFil.practiceNext,
                          headline: StringsFil.upcomingLabel(
                            c.nextPracticeAt,
                            c.nextPracticeAt.subtract(const Duration(days: 1)),
                          ),
                        ),
                        Text(
                          StringsFil.practiceNoScore,
                          textAlign: TextAlign.center,
                          style: text.bodySmall?.copyWith(
                            color: AlalayTheme.inkMuted,
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
            ),
          ),
          _BottomActions(
            children: [
              if (invited) ...[
                _Cta(
                  label: StringsFil.simulan,
                  icon: Icons.play_arrow,
                  onPressed: c.accept,
                ),
                gap,
                _Cta(
                  label: StringsFil.mamayaNaLang,
                  outlined: true,
                  onPressed: c.later,
                ),
              ] else if (asking)
                _Cta(
                  label: StringsFil.hindiKoMaalala,
                  outlined: true,
                  onPressed: c.dontRemember,
                )
              else if (done)
                _Cta(
                  label: StringsFil.backHome,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  IconData _iconFor(PracticeSource source) => switch (source) {
    PracticeSource.medicine => Icons.medication_outlined,
    PracticeSource.reminder => Icons.calendar_today_outlined,
    PracticeSource.memory => Icons.description_outlined,
  };
}

/// "Tanong 2 sa 3" as dots: yellow for the question being asked, white for
/// the ones done, dim for the rest (PracticeQ in the refs).
class _Dots extends StatelessWidget {
  const _Dots({required this.total, required this.current});

  final int total;
  final int current;

  @override
  Widget build(BuildContext context) {
    if (total <= 0) return const SizedBox.shrink();
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: AlalayTheme.space8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= total; i++)
              AnimatedContainer(
                duration: Motion.duration(context),
                curve: AlalayTheme.motionCurve,
                width: i == current ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: i == current
                      ? AlalayTheme.accent
                      : AlalayTheme.onPrimary.withValues(
                          alpha: i < current ? 0.9 : 0.35,
                        ),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

enum _Result { right, miss, done }

/// Disc above the feedback: a yellow check when right, a soft heart when
/// missed ("Ayos lang po."), a yellow heart when the session is done.
class _ResultDisc extends StatelessWidget {
  const _ResultDisc({required this.kind});

  final _Result kind;

  @override
  Widget build(BuildContext context) => Center(
    child: ExcludeSemantics(
      child: SuccessCheck(
        child: Container(
          width: AlalayTheme.iconDisc * 1.4,
          height: AlalayTheme.iconDisc * 1.4,
          decoration: BoxDecoration(
            color: kind == _Result.miss ? AlalayTheme.card : AlalayTheme.accent,
            shape: BoxShape.circle,
          ),
          child: Icon(
            kind == _Result.right ? Icons.check : Icons.favorite_border,
            size: 44,
            color: AlalayTheme.ink,
          ),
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

/// Full-width pill: yellow, or outlined with a soft border when [outlined].
class _Cta extends StatelessWidget {
  const _Cta({
    required this.label,
    required this.onPressed,
    this.icon,
    this.outlined = false,
  });

  final String label;
  final IconData? icon;
  final VoidCallback onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final text = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(label, maxLines: 1),
    );
    if (outlined) {
      return OutlinedButton(onPressed: onPressed, child: text);
    }
    return icon == null
        ? ElevatedButton(onPressed: onPressed, child: text)
        : ElevatedButton.icon(
            onPressed: onPressed,
            icon: Icon(icon),
            label: text,
          );
  }
}
