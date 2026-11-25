import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../models/reminder_response.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';

/// The reminder alert (PA-02, PA-03, PA-04): the question in large text, a
/// spoken and captioned copy, a slow flash, and three big answers.
///
/// Opened by an alert or a notification tap with a [reminderId], or from the
/// menu without one, when it only shows the next reminder.
class PaalalaScreen extends StatefulWidget {
  const PaalalaScreen({super.key, this.reminderId});

  final int? reminderId;

  @override
  State<PaalalaScreen> createState() => _PaalalaScreenState();
}

class _PaalalaScreenState extends State<PaalalaScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final c = context.read<PaalalaController>();
      final id = widget.reminderId;
      id == null ? c.loadUpcoming() : c.open(id);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PaalalaController>();
    final text = Theme.of(context).textTheme;
    final current = c.current;
    final asking =
        c.phase == PaalalaPhase.asking || c.phase == PaalalaPhase.listening;
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.paalalaTitle)),
      body: SafeArea(
        child: _Flash(
          active: asking,
          child: Padding(
            padding: const EdgeInsets.all(AlalayTheme.gutter),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (c.phase == PaalalaPhase.idle) ...[
                          Text(StringsFil.nextReminder, style: text.titleLarge),
                          const SizedBox(height: 8),
                          Text(
                            current == null
                                ? StringsFil.noReminder
                                : '${current.title}\n'
                                      '${ReplyTemplates.dayName(current.dueAt)}, '
                                      '${ReplyTemplates.clockPhrase(current.dueAt)}',
                            style: text.headlineSmall,
                          ),
                        ] else if (current != null) ...[
                          Text(current.title, style: text.headlineMedium),
                          const SizedBox(height: 16),
                        ],
                        CaptionView(
                          text: c.caption,
                          speaking: c.isSpeaking,
                          onRepeat: c.repeatCaption,
                          onSlower: c.repeatSlower,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (asking)
                  _Answers(
                    listening: c.phase == PaalalaPhase.listening,
                    onAnswer: c.answer,
                    onListen: c.listen,
                  )
                else
                  _BigButton(
                    label: StringsFil.isara,
                    icon: Icons.close,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Answers extends StatelessWidget {
  const _Answers({
    required this.listening,
    required this.onAnswer,
    required this.onListen,
  });

  final bool listening;
  final ValueChanged<ReminderAnswer> onAnswer;
  final VoidCallback onListen;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BigButton(
          label: StringsFil.oo,
          icon: Icons.check,
          color: AlalayTheme.confirm,
          onPressed: () => onAnswer(ReminderAnswer.oo),
        ),
        const SizedBox(height: 12),
        // Each label has an icon, so meaning never rests on colour alone.
        Row(
          children: [
            Expanded(
              child: _BigButton(
                label: StringsFil.hindiPa,
                icon: Icons.close,
                outlined: true,
                onPressed: () => onAnswer(ReminderAnswer.hindiPa),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _BigButton(
                label: StringsFil.mamayaNa,
                icon: Icons.schedule,
                outlined: true,
                onPressed: () => onAnswer(ReminderAnswer.mamayaNa),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _BigButton(
          label: listening ? StringsFil.nakikinig : StringsFil.speakQuestion,
          icon: Icons.mic,
          outlined: true,
          onPressed: listening ? null : onListen,
        ),
      ],
    );
  }
}

/// A full-width answer button at least [AlalayTheme.minButtonHeight] tall.
class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.color = AlalayTheme.primary,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final Color color;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    const size = Size.fromHeight(AlalayTheme.minButtonHeight);
    // Shrinks to fit instead of overflowing at the largest text size.
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [Icon(icon), const SizedBox(width: 8), Text(label)],
      ),
    );
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: outlined
          ? OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onPressed,
              child: content,
            )
          : ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: color,
                minimumSize: size,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: onPressed,
              child: content,
            ),
    );
  }
}

/// A slow background pulse while a question waits for an answer (CC-01).
/// Off when the phone asks for reduced motion.
class _Flash extends StatefulWidget {
  const _Flash({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_Flash> createState() => _FlashState();
}

class _FlashState extends State<_Flash> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  );

  @override
  void initState() {
    super.initState();
    if (widget.active) _pulse.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_Flash old) {
    super.didUpdateWidget(old);
    if (widget.active == old.active) return;
    if (widget.active) {
      _pulse.repeat(reverse: true);
    } else {
      _pulse.stop();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = !widget.active || MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: _pulse,
      child: widget.child,
      builder: (context, child) => ColoredBox(
        color: still
            ? AlalayTheme.background
            : Color.lerp(
                AlalayTheme.background,
                AlalayTheme.highlightPale,
                _pulse.value,
              )!,
        child: child,
      ),
    );
  }
}
