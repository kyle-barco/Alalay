import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../models/reminder.dart';
import '../../../models/reminder_response.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/icon_disc.dart';
import '../../widgets/page_header.dart';

/// The reminder alert (PA-02, PA-03, PA-04): the question in large text, a
/// spoken and captioned copy, a slow flash, and three big answers.
///
/// Opened by an alert or a notification tap with a [reminderId], or from the
/// menu without one, when it only shows the next reminder.
class PaalalaScreen extends StatefulWidget {
  const PaalalaScreen({super.key, this.reminderId});

  final int? reminderId;

  static String alertLabel(ReminderType t) => switch (t) {
    ReminderType.medicine => StringsFil.alertMedicine,
    ReminderType.appointment => StringsFil.alertAppointment,
    ReminderType.bill => StringsFil.alertBill,
    ReminderType.homeCheck => StringsFil.alertHomeCheck,
    ReminderType.custom => StringsFil.alertCustom,
  };

  static IconData alertIcon(ReminderType t) => switch (t) {
    ReminderType.medicine => Icons.medication_outlined,
    ReminderType.appointment => Icons.calendar_today_outlined,
    ReminderType.bill => Icons.receipt_long_outlined,
    ReminderType.homeCheck => Icons.door_front_door_outlined,
    ReminderType.custom => Icons.notifications_none,
  };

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
    final current = c.current;
    if (c.phase == PaalalaPhase.idle || current == null) {
      return _Upcoming(c: c);
    }
    return _Alert(c: c, reminder: current);
  }
}

/// Opened from the menu: the next reminder on a light page.
class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.c});

  final PaalalaController c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final current = c.current;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const PageHeader(
            title: StringsFil.paalalaTitle,
            heading: StringsFil.nextReminder,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AlalayTheme.gutter),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AlalayTheme.space16),
                    child: Row(
                      children: [
                        IconDisc(
                          icon: current == null
                              ? Icons.notifications_none
                              : PaalalaScreen.alertIcon(current.type),
                          soft: true,
                          size: AlalayTheme.headerBar,
                        ),
                        const SizedBox(width: AlalayTheme.space12),
                        Expanded(
                          child: Text(
                            current == null
                                ? StringsFil.noReminder
                                : '${current.title}\n'
                                      '${ReplyTemplates.dayName(current.dueAt)}, '
                                      '${ReplyTemplates.clockPhrase(current.dueAt)}',
                            style: text.titleMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AlalayTheme.space16),
                CaptionView(
                  text: c.caption,
                  speaking: c.isSpeaking,
                  onRepeat: c.repeatCaption,
                  onSlower: c.repeatSlower,
                ),
              ],
            ),
          ),
          _Footer(
            child: ElevatedButton.icon(
              icon: const Icon(Icons.close),
              label: const Text(StringsFil.isara),
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: const EdgeInsets.all(AlalayTheme.space16),
      child: child,
    ),
  );
}

/// The alert itself (AlertMed, AlertDate, AlertHome in the refs): dark
/// screen in a pulsing yellow frame, the kind and time, a yellow disc, the
/// question as a large caption, then "Oo", "Hindi pa" and "Mamaya na".
class _Alert extends StatelessWidget {
  const _Alert({required this.c, required this.reminder});

  final PaalalaController c;
  final Reminder reminder;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final asking =
        c.phase == PaalalaPhase.asking || c.phase == PaalalaPhase.listening;
    const disc = AlalayTheme.iconDisc * 1.4;
    return Scaffold(
      backgroundColor: AlalayTheme.inkDark,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AlalayTheme.space12),
          child: _Frame(
            active: asking,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AlalayTheme.space16),
                    child: Column(
                      children: [
                        Text(
                          PaalalaScreen.alertLabel(reminder.type),
                          textAlign: TextAlign.center,
                          style: text.labelSmall?.copyWith(
                            color: AlalayTheme.accent,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: AlalayTheme.space4),
                        Text(
                          ReplyTemplates.clockPhrase(reminder.dueAt),
                          textAlign: TextAlign.center,
                          style: text.headlineMedium?.copyWith(
                            color: AlalayTheme.onPrimary,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        const SizedBox(height: AlalayTheme.space16),
                        ExcludeSemantics(
                          child: Container(
                            width: disc,
                            height: disc,
                            decoration: const BoxDecoration(
                              color: AlalayTheme.accent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              PaalalaScreen.alertIcon(reminder.type),
                              size: 44,
                              color: AlalayTheme.ink,
                            ),
                          ),
                        ),
                        const SizedBox(height: AlalayTheme.space20),
                        CaptionView(
                          text: c.caption,
                          speaking: c.isSpeaking,
                          onRepeat: c.repeatCaption,
                          onSlower: c.repeatSlower,
                          onDark: true,
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AlalayTheme.space12,
                    0,
                    AlalayTheme.space12,
                    AlalayTheme.space12,
                  ),
                  child: asking
                      ? _Answers(
                          listening: c.phase == PaalalaPhase.listening,
                          onAnswer: c.answer,
                          onListen: c.listen,
                        )
                      : _BigButton(
                          label: StringsFil.isara,
                          icon: Icons.close,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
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
    const gap = SizedBox(height: AlalayTheme.space12);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _BigButton(
          label: StringsFil.oo,
          icon: Icons.check,
          onPressed: () => onAnswer(ReminderAnswer.oo),
        ),
        gap,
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
            const SizedBox(width: AlalayTheme.space12),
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
        gap,
        _BigButton(
          label: listening ? StringsFil.nakikinig : StringsFil.speakQuestion,
          icon: Icons.mic_none,
          outlined: true,
          onPressed: listening ? null : onListen,
        ),
      ],
    );
  }
}

/// A full-width answer pill at least [AlalayTheme.minButtonHeight] tall:
/// yellow, or white-outlined on the dark alert when [outlined].
class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    const size = Size.fromHeight(AlalayTheme.minButtonHeight);
    const pad = EdgeInsets.symmetric(horizontal: AlalayTheme.space8);
    // Shrinks to fit instead of overflowing at the largest text size.
    final content = FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon),
          const SizedBox(width: AlalayTheme.space8),
          Text(label),
        ],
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
                padding: pad,
                foregroundColor: AlalayTheme.onPrimary,
                backgroundColor: Colors.transparent,
                side: const BorderSide(
                  color: AlalayTheme.onDarkMuted,
                  width: AlalayTheme.borderThin,
                ),
              ),
              onPressed: onPressed,
              child: content,
            )
          : ElevatedButton(
              style: ElevatedButton.styleFrom(minimumSize: size, padding: pad),
              onPressed: onPressed,
              child: content,
            ),
    );
  }
}

/// The yellow frame of the alert. While a question waits for an answer it
/// pulses slowly (CC-01); still when the phone asks for reduced motion.
class _Frame extends StatefulWidget {
  const _Frame({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  State<_Frame> createState() => _FrameState();
}

class _FrameState extends State<_Frame> with SingleTickerProviderStateMixin {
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
  void didUpdateWidget(_Frame old) {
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
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AlalayTheme.radiusSheet),
          border: Border.all(
            color: still
                ? AlalayTheme.accent
                : Color.lerp(
                    AlalayTheme.accent.withValues(alpha: 0.35),
                    AlalayTheme.accent,
                    _pulse.value,
                  )!,
            width: AlalayTheme.borderStrong,
          ),
        ),
        child: child,
      ),
    );
  }
}
