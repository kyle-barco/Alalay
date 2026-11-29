import 'package:flutter/material.dart';

import '../../controllers/paalala_controller.dart';
import '../../models/reminder.dart';
import '../../utils/strings_fil.dart';
import 'list_row.dart';

/// Icon of a reminder by its kind (PaalalaList, Kasaysayan).
IconData reminderIcon(ReminderType t) => switch (t) {
  ReminderType.medicine => Icons.medication_outlined,
  ReminderType.appointment => Icons.calendar_today_outlined,
  ReminderType.bill => Icons.receipt_long_outlined,
  ReminderType.homeCheck => Icons.door_front_door_outlined,
  ReminderType.custom => Icons.notifications_none,
};

/// The status pill of a reminder: its words always say what happened, the
/// colour only backs them up.
Widget reminderPill(ReminderEntry e) {
  final at = e.answeredAt;
  return switch (e.outcome) {
    ReminderOutcome.answered => TagPill(
      label: at == null ? StringsFil.pillAnswered : StringsFil.answeredPill(at),
      tone: PillTone.success,
    ),
    ReminderOutcome.upcoming => const TagPill(label: StringsFil.pillLater),
    ReminderOutcome.waiting => const TagPill(
      label: StringsFil.pillNotYet,
      tone: PillTone.warning,
    ),
    ReminderOutcome.missed => const TagPill(
      label: StringsFil.pillMissed,
      tone: PillTone.danger,
    ),
    ReminderOutcome.expired => const TagPill(label: StringsFil.pillExpired),
  };
}

/// One reminder as a flat list row with its status pill.
class ReminderRow extends StatelessWidget {
  const ReminderRow({
    super.key,
    required this.entry,
    this.subtitle,
    this.divider = true,
  });

  final ReminderEntry entry;

  /// Defaults to the time of day.
  final String? subtitle;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final r = entry.reminder;
    return ListRow(
      icon: reminderIcon(r.type),
      title: r.title,
      subtitle: subtitle ?? StringsFil.clockLabel(r.dueAt),
      trailing: reminderPill(entry),
      divider: divider,
    );
  }
}
