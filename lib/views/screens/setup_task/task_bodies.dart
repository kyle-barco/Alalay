import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_task_controller.dart';
import '../../../models/app_settings.dart';
import '../../../models/medicine.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/labeled_field.dart';
import '../../widgets/list_row.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/pill_segments.dart';
import '../setup/setup_parts.dart';

/// The bodies of the Home setup cards' tasks, moved from the old Setup.

// ------------------------------------------------- Own or shared phone
class PhoneLockTaskBody extends StatefulWidget {
  const PhoneLockTaskBody({super.key});

  @override
  State<PhoneLockTaskBody> createState() => _PhoneLockTaskBodyState();
}

class _PhoneLockTaskBodyState extends State<PhoneLockTaskBody> {
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _again = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _again.dispose();
    super.dispose();
  }

  /// "Ako lang po" deletes the PIN, so the typed digits go too.
  void _chooseOwnPhone(SetupTaskController c) {
    _pin.clear();
    _again.clear();
    c.setSharedPhone(false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupTaskController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SetupChoiceCard(
          selected: !c.sharedPhone,
          semanticLabel: StringsFil.ownPhone,
          onTap: () => _chooseOwnPhone(c),
          child: Text(StringsFil.ownPhone, style: plainStyle(text.titleMedium)),
        ),
        const SizedBox(height: AlalayTheme.space12),
        SetupChoiceCard(
          selected: c.sharedPhone,
          semanticLabel: StringsFil.sharedPhone,
          onTap: () => c.setSharedPhone(true),
          subtitle: StringsFil.sharedPhoneHint,
          child: Text(
            StringsFil.sharedPhone,
            style: plainStyle(text.titleMedium),
          ),
        ),
        if (c.sharedPhone) ...[
          const SizedBox(height: AlalayTheme.space20),
          // The PIN is always needed; Magpatuloy saves it.
          if (c.pinSet)
            SavedRow(label: ReplyTemplates.pinSaved)
          else ...[
            LabeledField(
              label: StringsFil.pinLabel,
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              onChanged: c.setPinDraft,
            ),
            const SizedBox(height: AlalayTheme.space8),
            LabeledField(
              label: StringsFil.pinAgainLabel,
              controller: _again,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              onChanged: c.setPinAgainDraft,
              errorText: c.pinError,
            ),
          ],
          // Optional: fingerprint on top of the PIN.
          if (c.fingerprintAvailable != false) ...[
            const SizedBox(height: AlalayTheme.space12),
            SetupChoiceCard(
              selected: c.lockMethod == LockMethod.fingerprint,
              semanticLabel: StringsFil.lockFingerprint,
              onTap: c.toggleFingerprint,
              subtitle: StringsFil.lockFingerprintHint,
              child: Text(
                StringsFil.lockFingerprint,
                style: plainStyle(text.titleMedium),
              ),
            ),
          ],
          const SizedBox(height: AlalayTheme.space12),
          Text(StringsFil.lockNote, style: text.bodyMedium),
        ],
      ],
    );
  }
}

// ------------------------------------------- Medicine schedules (no dose)
class MedicinesTaskBody extends StatefulWidget {
  const MedicinesTaskBody({super.key});

  @override
  State<MedicinesTaskBody> createState() => _MedicinesTaskBodyState();
}

class _MedicinesTaskBodyState extends State<MedicinesTaskBody> {
  /// The four usual times of day (SetupMedSched).
  static const List<(int, int)> _slots = [(8, 0), (12, 0), (14, 0), (20, 0)];

  final TextEditingController _name = TextEditingController();
  final TextEditingController _days = TextEditingController();
  final List<DailyTime> _times = [];
  bool _maintenance = true;
  bool _taking = false;
  int? _purpose;

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    super.dispose();
  }

  void _toggle(DailyTime t) => setState(() {
    _times.contains(t) ? _times.remove(t) : _times.add(t);
  });

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 8, minute: 0),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked == null) return;
    final time = DailyTime(picked.hour, picked.minute);
    if (!_times.contains(time)) setState(() => _times.add(time));
  }

  void _choosePurpose(int i) {
    setState(() {
      _purpose = i;
      // "Iba pa" leaves the name for the senior to type.
      _name.text = i == StringsFil.purposeChips.length - 1
          ? ''
          : 'Gamot sa ${StringsFil.purposeChips[i].toLowerCase()}';
    });
  }

  Future<void> _skip(SetupTaskController c) async {
    final navigator = Navigator.of(context);
    if (await c.skipMedicines()) navigator.pop(true);
  }

  Future<void> _add(SetupTaskController c) async {
    final days = _maintenance ? null : int.tryParse(_days.text.trim());
    final proposed = await c.proposeMedicine(
      _name.text,
      List.of(_times),
      _maintenance ? null : (days ?? 0),
    );
    if (proposed && mounted) {
      setState(() {
        _name.clear();
        _days.clear();
        _times.clear();
        _maintenance = true;
        _purpose = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupTaskController>();
    final text = Theme.of(context).textTheme;
    final pending = c.pendingMedicine;
    final showForm = _taking || c.schedules.isNotEmpty || pending != null;
    if (!showForm) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SetupChoiceCard(
            selected: false,
            semanticLabel: StringsFil.yesTakeMeds,
            onTap: () => setState(() => _taking = true),
            child: Text(
              StringsFil.yesTakeMeds,
              style: plainStyle(text.titleMedium),
            ),
          ),
          const SizedBox(height: AlalayTheme.space12),
          SetupChoiceCard(
            selected: false,
            semanticLabel: StringsFil.walaAkongGamot,
            onTap: () => _skip(c),
            child: Text(
              StringsFil.walaAkongGamot,
              style: plainStyle(text.titleMedium),
            ),
          ),
        ],
      );
    }
    final suggestion = _times.isEmpty
        ? null
        : SetupTaskController.suggestName(_times);
    final custom = [
      for (final t in _times)
        if (!_slots.contains((t.hour, t.minute))) t,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pending != null) ...[
          ConfirmCard(
            question: c.pendingMedicineQuestion!,
            onYes: c.confirmMedicine,
            onNo: c.rejectMedicine,
          ),
          const SizedBox(height: AlalayTheme.space20),
        ],
        for (final m in c.schedules)
          ListRow(
            icon: AlalayGlyph.medicine,
            title: m.name,
            subtitle:
                '${m.times.map((t) => spokenClock(t.hour, t.minute)).join(', ')} · '
                '${m.durationDays == null ? StringsFil.maintenance : '${m.durationDays} ${StringsFil.daysSuffix}'}',
            trailing: IconButton(
              tooltip: StringsFil.removeMedicine,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => c.removeMedicine(m),
            ),
          ),
        const SizedBox(height: AlalayTheme.space12),
        Text(StringsFil.forWhat, style: text.titleSmall),
        const SizedBox(height: AlalayTheme.space4),
        Wrap(
          spacing: AlalayTheme.space8,
          children: [
            for (final (i, label) in StringsFil.purposeChips.indexed)
              PillChip(
                label: label,
                selected: _purpose == i,
                onTap: () => _choosePurpose(i),
              ),
          ],
        ),
        const SizedBox(height: AlalayTheme.space12),
        LabeledField(
          label: StringsFil.medicineName,
          controller: _name,
          textCapitalization: TextCapitalization.sentences,
          hintText: StringsFil.medicineNameHint,
          helperText: suggestion == null
              ? null
              : '${StringsFil.medicineNameSuggested}: $suggestion',
        ),
        const SizedBox(height: AlalayTheme.space16),
        Text(StringsFil.whatTime, style: text.titleSmall),
        const SizedBox(height: AlalayTheme.space8),
        for (var row = 0; row < _slots.length; row += 2) ...[
          Row(
            children: [
              for (var i = row; i < row + 2; i++) ...[
                if (i > row) const SizedBox(width: AlalayTheme.space8),
                Expanded(
                  child: _SlotTile(
                    name: StringsFil.slotNames[i],
                    time: StringsFil.clockLabel(
                      DateTime(2000, 1, 1, _slots[i].$1, _slots[i].$2),
                    ),
                    selected: _times.contains(
                      DailyTime(_slots[i].$1, _slots[i].$2),
                    ),
                    onTap: () => _toggle(DailyTime(_slots[i].$1, _slots[i].$2)),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AlalayTheme.space8),
        ],
        Wrap(
          spacing: AlalayTheme.space8,
          runSpacing: AlalayTheme.space8,
          children: [
            for (final t in custom)
              InputChip(
                label: Text(
                  spokenClock(t.hour, t.minute),
                  style: text.bodyLarge,
                ),
                deleteButtonTooltipMessage: StringsFil.removeTime,
                onDeleted: () => setState(() => _times.remove(t)),
              ),
          ],
        ),
        TextButton.icon(
          icon: const AlalayIcon(AlalayGlyph.clock),
          label: const Text(StringsFil.addTime),
          onPressed: _pickTime,
        ),
        const SizedBox(height: AlalayTheme.space8),
        Text(StringsFil.howLong, style: text.titleSmall),
        const SizedBox(height: AlalayTheme.space8),
        PillSegments(
          labels: const [StringsFil.continuous, StringsFil.withEndDay],
          selected: _maintenance ? 0 : 1,
          onSelected: (i) => setState(() => _maintenance = i == 0),
        ),
        if (!_maintenance) ...[
          const SizedBox(height: AlalayTheme.space12),
          LabeledField(
            label: StringsFil.medicineDays,
            controller: _days,
            keyboardType: TextInputType.number,
            hintText: StringsFil.medicineDaysHint,
            suffixText: StringsFil.daysSuffix,
          ),
        ],
        const SizedBox(height: AlalayTheme.space12),
        if (c.medicineError != null) ...[
          Text(
            c.medicineError!,
            style: text.bodyLarge?.copyWith(color: context.colors.danger),
          ),
          const SizedBox(height: AlalayTheme.space12),
        ],
        ElevatedButton(
          onPressed: pending == null ? () => _add(c) : null,
          child: const Text(StringsFil.addMedicine),
        ),
      ],
    );
  }
}

/// One of the four time-of-day tiles: a square check, the name and the time.
class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.name,
    required this.time,
    required this.selected,
    required this.onTap,
  });

  final String name;
  final String time;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(AlalayTheme.radiusCard);
    return Semantics(
      button: true,
      selected: selected,
      label: '$name, $time',
      excludeSemantics: true,
      child: Material(
        color: selected ? AlalayTheme.accent : context.colors.card,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? context.colors.selectedEdge : context.colors.card,
            width: 2,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(AlalayTheme.space12),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: selected
                      ? AlalayTheme.onAccent
                      : context.colors.outlineSoft,
                ),
                const SizedBox(width: AlalayTheme.space8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: text.titleSmall?.copyWith(
                          color: selected
                              ? AlalayTheme.onAccent
                              : context.colors.ink,
                        ),
                      ),
                      Text(
                        time,
                        style: text.bodySmall?.copyWith(
                          color: selected
                              ? AlalayTheme.onAccent
                              : context.colors.ink,
                        ),
                      ),
                    ],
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

// ---------------------------------------------------------- Practice time
class PracticeTaskBody extends StatelessWidget {
  const PracticeTaskBody({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupTaskController>();
    final text = Theme.of(context).textTheme;
    Future<void> pick() async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: c.practiceHour, minute: c.practiceMinute),
        initialEntryMode: TimePickerEntryMode.input,
      );
      if (picked != null) c.setPracticeTime(picked.hour, picked.minute);
    }

    const options = [
      (StringsFil.practiceMorning, 9, 0),
      (StringsFil.practiceAfternoon, 15, 0),
      (StringsFil.practiceEvening, 19, 0),
    ];
    final custom = !options.any(
      (o) => o.$2 == c.practiceHour && o.$3 == c.practiceMinute,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (name, h, m) in options) ...[
          SetupChoiceCard(
            selected: c.practiceHour == h && c.practiceMinute == m,
            semanticLabel: '$name ${spokenClock(h, m)}',
            onTap: () => c.setPracticeTime(h, m),
            child: Text(
              '$name · ${StringsFil.clockLabel(DateTime(2000, 1, 1, h, m))}',
              style: plainStyle(text.titleMedium),
            ),
          ),
          const SizedBox(height: AlalayTheme.space12),
        ],
        if (custom)
          Text(
            spokenClock(c.practiceHour, c.practiceMinute),
            textAlign: TextAlign.center,
            style: text.titleMedium,
          ),
        TextButton.icon(
          icon: const AlalayIcon(AlalayGlyph.clock),
          label: const Text(StringsFil.changeTime),
          onPressed: pick,
        ),
      ],
    );
  }
}

// -------------------------------------------- Family number and names
class FamilyTaskBody extends StatefulWidget {
  const FamilyTaskBody({super.key});

  @override
  State<FamilyTaskBody> createState() => _FamilyTaskBodyState();
}

class _FamilyTaskBodyState extends State<FamilyTaskBody> {
  late final SetupTaskController _c = context.read<SetupTaskController>();
  late final TextEditingController _phone = TextEditingController(
    text: _c.familyPhone,
  );
  late final TextEditingController _familyName = TextEditingController(
    text: _c.familyName,
  );
  late final TextEditingController _yourName = TextEditingController(
    text: _c.yourName,
  );

  Future<void> _skip(SetupTaskController c) async {
    final navigator = Navigator.of(context);
    if (await c.skipFamily()) navigator.pop(true);
  }

  @override
  void dispose() {
    _phone.dispose();
    _familyName.dispose();
    _yourName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupTaskController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LabeledField(
          label: StringsFil.familyPhoneLabel,
          controller: _phone,
          keyboardType: TextInputType.phone,
          onChanged: c.setFamilyPhone,
          hintText: StringsFil.familyPhoneHint,
          errorText: c.phoneError,
        ),
        const SizedBox(height: AlalayTheme.fieldGap),
        LabeledField(
          label: StringsFil.familyName,
          controller: _familyName,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setFamilyName,
        ),
        const SizedBox(height: AlalayTheme.fieldGap),
        LabeledField(
          label: StringsFil.yourName,
          controller: _yourName,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setYourName,
        ),
        const SizedBox(height: AlalayTheme.space8),
        Text(StringsFil.namesNote, style: text.bodyMedium),
        const SizedBox(height: AlalayTheme.space12),
        Text(StringsFil.familyPairingLater, style: text.bodySmall),
        const SizedBox(height: AlalayTheme.space16),
        OutlinedButton(
          onPressed: c.saving ? null : () => _skip(c),
          child: const Text(StringsFil.noFamilyToAdd),
        ),
      ],
    );
  }
}
