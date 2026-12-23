import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../models/medicine.dart';
import '../../../models/reminder.dart';
import '../../../routes/app_routes.dart';
import '../../../models/reminder_response.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/list_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/pill_segments.dart';
import '../../widgets/reminder_rows.dart';
import '../../widgets/page_header.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/status_bar_icons.dart';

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

  static AlalayGlyph alertIcon(ReminderType t) => switch (t) {
    ReminderType.medicine => AlalayGlyph.medicine,
    ReminderType.appointment => AlalayGlyph.calendar,
    ReminderType.bill => AlalayGlyph.document,
    ReminderType.homeCheck => AlalayGlyph.door,
    ReminderType.custom => AlalayGlyph.bell,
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
      if (id == null) {
        c.loadList();
        c.loadUpcoming();
      } else {
        c.open(id);
      }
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

/// Opened from the menu: the reminder list (PaalalaList-Light.png) with
/// Ngayon, Gamot and Mga petsa, and a link to Kasaysayan.
class _Upcoming extends StatelessWidget {
  const _Upcoming({required this.c});

  final PaalalaController c;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final tab = c.tab;
    return Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: StringsFil.paalalaTitle,
            heading: StringsFil.reminderListHeading,
            subtitle: ReplyTemplates.dayName(c.now),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutterWide,
                AlalayTheme.space8,
                AlalayTheme.gutterWide,
                AlalayTheme.gutter,
              ),
              children: [
                PillSegments(
                  labels: const [
                    StringsFil.tabNgayon,
                    StringsFil.tabGamot,
                    StringsFil.tabPetsa,
                  ],
                  selected: tab.index,
                  onSelected: (i) => c.setTab(PaalalaTab.values[i]),
                ),
                const SizedBox(height: AlalayTheme.space12),
                if (c.activePattern != null) ...[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AlalayTheme.space12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.activePattern!.question,
                            style: text.bodyLarge,
                          ),
                          const SizedBox(height: AlalayTheme.space8),
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: c.declineActivePattern,
                                  child: const Text('Hindi, salamat'),
                                ),
                              ),
                              const SizedBox(width: AlalayTheme.space8),
                              Expanded(
                                child: FilledButton(
                                  onPressed: c.acceptActivePattern,
                                  child: const Text('Oo, idagdag'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: AlalayTheme.space12),
                ],
                ..._tabBody(context, text),
                const SizedBox(height: AlalayTheme.space16),
                Center(
                  child: TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.kasaysayan),
                    child: const Text(
                      StringsFil.kasaysayan,
                      style: TextStyle(decoration: TextDecoration.underline),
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

  List<Widget> _tabBody(BuildContext context, TextTheme text) {
    Widget empty(String s) => Padding(
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space24),
      child: Text(s, textAlign: TextAlign.center, style: text.bodyLarge),
    );
    switch (c.tab) {
      case PaalalaTab.today:
        final list = c.todayEntries;
        return [
          Padding(
            padding: const EdgeInsets.only(bottom: AlalayTheme.space4),
            child: Text(StringsFil.listToday, style: text.titleSmall),
          ),
          if (list.isEmpty)
            empty(StringsFil.emptyToday)
          else
            for (final (i, e) in list.indexed)
              ReminderRow(entry: e, divider: i < list.length - 1),
        ];
      case PaalalaTab.medicines:
        final list = c.medicineList;
        return [
          Padding(
            padding: const EdgeInsets.only(bottom: AlalayTheme.space4),
            child: Text(StringsFil.listMedicines, style: text.titleSmall),
          ),
          if (list.isEmpty)
            empty(StringsFil.emptyMedicines)
          else
            for (final m in list)
              ListCard(
                icon: AlalayGlyph.medicine,
                headline: m.name,
                sub:
                    '${m.times.map((t) => StringsFil.clockLabel(DateTime(2000, 1, 1, t.hour, t.minute))).join(', ')}'
                    ' \u00B7 ${m.endDate == null ? StringsFil.maintenance : '${StringsFil.hanggang} ${ReplyTemplates.monthDay(m.endDate!)}'}',
                trailing: TagPill(
                  label: m.addedBy == MedicineAddedBy.senior
                      ? StringsFil.addedBySenior
                      : StringsFil.addedByFamily,
                ),
              ),
        ];
      case PaalalaTab.dates:
        final list = c.dateEntries;
        return [
          Padding(
            padding: const EdgeInsets.only(bottom: AlalayTheme.space4),
            child: Text(StringsFil.listDates, style: text.titleSmall),
          ),
          if (list.isEmpty)
            empty(StringsFil.emptyDates)
          else
            for (final (i, e) in list.indexed)
              ReminderRow(
                entry: e,
                subtitle: StringsFil.upcomingLabel(e.reminder.dueAt, c.now),
                divider: i < list.length - 1,
              ),
        ];
    }
  }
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
    return StatusBarIcons.onDark(
      child: Scaffold(
        backgroundColor: context.colors.inkDark,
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
                            StringsFil.clockLabel(reminder.dueAt),
                            textAlign: TextAlign.center,
                            style: text.displaySmall?.copyWith(
                              color: AlalayTheme.onPrimary,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                          const SizedBox(height: AlalayTheme.space16),
                          ExcludeSemantics(
                            child: Container(
                              width: disc,
                              height: disc,
                              decoration: BoxDecoration(
                                color: AlalayTheme.accent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: context.colors.cardDark,
                                  width: AlalayTheme.space8,
                                ),
                              ),
                              child: AlalayIcon(
                                PaalalaScreen.alertIcon(reminder.type),
                                size: 44,
                                color: AlalayTheme.onAccent,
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
                          if (asking) ...[
                            const SizedBox(height: AlalayTheme.space12),
                            Text(
                              reminder.type == ReminderType.homeCheck
                                  ? StringsFil.homeCheckNote(reminder.dueAt)
                                  : StringsFil.alertFootnote(
                                      Reminder.repeatInterval.inMinutes,
                                    ),
                              textAlign: TextAlign.center,
                              style: text.labelSmall?.copyWith(
                                color: context.colors.onDarkSoft,
                              ),
                            ),
                          ],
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
                            icon: AlalayGlyph.close,
                            onPressed: () => Navigator.of(context).maybePop(),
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
          icon: AlalayGlyph.check,
          onPressed: () => onAnswer(ReminderAnswer.oo),
        ),
        gap,
        // The words carry the meaning, so these two need no icon.
        _BigButton(
          label: StringsFil.hindiPa,
          outlined: true,
          onPressed: () => onAnswer(ReminderAnswer.hindiPa),
        ),
        gap,
        _BigButton(
          label: StringsFil.mamayaNa,
          outlined: true,
          onPressed: () => onAnswer(ReminderAnswer.mamayaNa),
        ),
        gap,
        _BigButton(
          label: listening ? StringsFil.nakikinig : StringsFil.speakQuestion,
          icon: AlalayGlyph.mic,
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
    this.icon,
    required this.onPressed,
    this.outlined = false,
  });

  final String label;
  final AlalayGlyph? icon;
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
          if (icon != null) ...[
            AlalayIcon(icon!),
            const SizedBox(width: AlalayTheme.space8),
          ],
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
                side: BorderSide(color: context.colors.onDarkMuted, width: 1),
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
