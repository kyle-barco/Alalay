import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_controller.dart';
import '../../../models/app_permission.dart';
import '../../../models/app_settings.dart';
import '../../../models/medicine.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/option_tile.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/pill_segments.dart';
import '../../widgets/alalay_icons.dart';

/// The body of the current Setup step.
class SetupStepBody extends StatelessWidget {
  const SetupStepBody({super.key, required this.step});

  final SetupStep step;

  @override
  Widget build(BuildContext context) => switch (step) {
    SetupStep.language => const _LanguageStep(),
    SetupStep.consent => const _ConsentStep(),
    SetupStep.phone => const _PhoneStep(),
    SetupStep.reading => const _ReadingStep(),
    SetupStep.listening => const _ListeningStep(),
    SetupStep.voiceCheck => const _VoiceCheckStep(),
    SetupStep.medicines => const _MedicinesStep(),
    SetupStep.practice => const _PracticeStep(),
    SetupStep.family => const _FamilyStep(),
    SetupStep.permissions => const _PermissionsStep(),
    SetupStep.done => const _DoneStep(),
  };
}

String _clock(int hour, int minute) =>
    ReplyTemplates.clockPhrase(DateTime(2000, 1, 1, hour, minute));

/// [style] without its colour, so a choice card can colour it (ink on the
/// yellow selected card in both themes).
TextStyle _plain(TextStyle? style) => TextStyle(
  fontSize: style?.fontSize,
  fontWeight: style?.fontWeight,
  height: style?.height,
);

/// A large choice card with a check mark when selected (never colour only).
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
    this.subtitle,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: OptionTile(
        selected: selected,
        onTap: onTap,
        subtitle: subtitle,
        child: child,
      ),
    );
  }
}

// ---------------------------------------------------------------- SU-01
class _LanguageStep extends StatelessWidget {
  const _LanguageStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final current = c.settings.language;
    const langs = [
      (AppLanguage.filipino, StringsFil.langFilipino),
      (AppLanguage.english, StringsFil.langEnglish),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillSegments(
          labels: [for (final l in langs) l.$2],
          selected: langs.indexWhere((l) => l.$1 == current),
          onSelected: (i) => c.chooseLanguage(langs[i].$1),
        ),
        if (current == AppLanguage.english) ...[
          const SizedBox(height: 12),
          Text(
            StringsFil.englishNote,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-06
class _ConsentStep extends StatefulWidget {
  const _ConsentStep();

  @override
  State<_ConsentStep> createState() => _ConsentStepState();
}

class _ConsentStepState extends State<_ConsentStep> {
  /// null until the senior answers the little quiz. It teaches; it does not
  /// block (only the checkbox does, SU-06).
  bool? _quizRight;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    Widget bullet(String s) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AlalayIcon(AlalayGlyph.check, size: 18),
          const SizedBox(width: 12),
          Expanded(child: Text(s, style: text.bodyMedium)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bullet(StringsFil.termsLocal),
        bullet(StringsFil.termsMasked),
        bullet(StringsFil.termsNotDoctor),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.card,
            borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(StringsFil.termsQuiz, style: text.titleSmall),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  PillChip(
                    label: StringsFil.quizPhone,
                    selected: _quizRight == true,
                    onTap: () => setState(() => _quizRight = true),
                  ),
                  PillChip(
                    label: StringsFil.quizInternet,
                    selected: _quizRight == false,
                    onTap: () => setState(() => _quizRight = false),
                  ),
                ],
              ),
              if (_quizRight != null) ...[
                const SizedBox(height: 8),
                Text(
                  _quizRight! ? StringsFil.quizRight : StringsFil.quizWrong,
                  style: text.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(StringsFil.termsReadAll, style: text.titleSmall),
          children: [
            Text(StringsFil.consentBody, style: text.bodyMedium),
            const SizedBox(height: 8),
            Text(StringsFil.consentFormNote, style: text.bodySmall),
          ],
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: c.consentAccepted,
          onChanged: (v) => c.setConsent(v ?? false),
          title: Text(StringsFil.consentCheck, style: text.bodyMedium),
        ),
      ],
    );
  }
}

// ------------------------------------------------- Own or shared phone
class _PhoneStep extends StatefulWidget {
  const _PhoneStep();

  @override
  State<_PhoneStep> createState() => _PhoneStepState();
}

class _PhoneStepState extends State<_PhoneStep> {
  final TextEditingController _pin = TextEditingController();
  final TextEditingController _again = TextEditingController();

  @override
  void dispose() {
    _pin.dispose();
    _again.dispose();
    super.dispose();
  }

  /// "Ako lang po" deletes the PIN, so the typed digits go too.
  void _chooseOwnPhone(SetupController c) {
    _pin.clear();
    _again.clear();
    c.setSharedPhone(false);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ChoiceCard(
          selected: !c.sharedPhone,
          semanticLabel: StringsFil.ownPhone,
          onTap: () => _chooseOwnPhone(c),
          child: Text(StringsFil.ownPhone, style: _plain(text.titleMedium)),
        ),
        const SizedBox(height: 12),
        _ChoiceCard(
          selected: c.sharedPhone,
          semanticLabel: StringsFil.sharedPhone,
          onTap: () => c.setSharedPhone(true),
          subtitle: StringsFil.sharedPhoneHint,
          child: Text(StringsFil.sharedPhone, style: _plain(text.titleMedium)),
        ),
        if (c.sharedPhone) ...[
          const SizedBox(height: 20),
          // The PIN is always needed; Magpatuloy saves it.
          if (c.pinSet)
            _SavedRow(label: ReplyTemplates.pinSaved)
          else ...[
            TextField(
              controller: _pin,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              style: text.headlineSmall,
              onChanged: c.setPinDraft,
              decoration: const InputDecoration(labelText: StringsFil.pinLabel),
            ),
            const SizedBox(height: 4),
            TextField(
              controller: _again,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              style: text.headlineSmall,
              onChanged: c.setPinAgainDraft,
              decoration: InputDecoration(
                labelText: StringsFil.pinAgainLabel,
                errorText: c.pinError,
                errorMaxLines: 3,
              ),
            ),
          ],
          // Optional: fingerprint on top of the PIN.
          if (c.fingerprintAvailable != false) ...[
            const SizedBox(height: 12),
            _ChoiceCard(
              selected: c.lockMethod == LockMethod.fingerprint,
              semanticLabel: StringsFil.lockFingerprint,
              onTap: c.toggleFingerprint,
              subtitle: StringsFil.lockFingerprintHint,
              child: Text(
                StringsFil.lockFingerprint,
                style: _plain(text.titleMedium),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(StringsFil.lockNote, style: text.bodyMedium),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-02
class _ReadingStep extends StatelessWidget {
  const _ReadingStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final base = Theme.of(context).textTheme.bodyMedium!;
    final chosen = c.chosenTextSize ?? c.settings.textSize;
    final appScaler = MediaQuery.textScalerOf(context);
    // Each sample is drawn at its own absolute size, ignoring the current
    // text scale, so the senior compares true sizes.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final size in SetupController.readingOptions) ...[
            Semantics(
              button: true,
              selected: chosen == size,
              label: '${StringsFil.readingSample}, laki ${size}x',
              excludeSemantics: true,
              child: OptionTile(
                outlined: true,
                selected: chosen == size,
                onTap: () => c.chooseTextSize(size),
                subtitle: size == AppSettings.emergencyTextSize
                    ? StringsFil.textEmergencyHint
                    : null,
                child: Text(
                  StringsFil.readingSample,
                  style: _plain(base).copyWith(fontSize: base.fontSize! * size),
                ),
              ),
            ),
            const SizedBox(height: AlalayTheme.space12),
          ],
          // The emergency size stretches every screen: ask first.
          if (c.pendingEmergencySize)
            MediaQuery(
              // Back to the senior's text size (the samples above ignore it).
              data: MediaQuery.of(context).copyWith(textScaler: appScaler),
              child: _ScrollIntoView(
                child: ConfirmCard(
                  question: ReplyTemplates.largestTextConfirm,
                  onYes: c.confirmEmergencySize,
                  onNo: c.cancelEmergencySize,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- SU-03
class _ListeningStep extends StatelessWidget {
  const _ListeningStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final s = c.settings;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: StringsFil.pakinggan,
          excludeSemantics: true,
          child: Material(
            color: context.colors.card,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: c.playSample,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AlalayTheme.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const AlalayIcon(
                        AlalayGlyph.play,
                        color: AlalayTheme.onAccent,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        StringsFil.pakinggangBoses,
                        style: text.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(StringsFil.volumeLabel, style: text.titleSmall),
        Row(
          children: [
            const AlalayIcon(AlalayGlyph.volume, size: 20),
            Expanded(
              child: Slider(
                value: s.volume.clamp(0.0, 1.0),
                onChanged: c.setVolumeValue,
                onChangeEnd: (_) => c.playSample(),
              ),
            ),
            const AlalayIcon(AlalayGlyph.volume, size: 20),
          ],
        ),
        const SizedBox(height: 12),
        Text(StringsFil.bilis, style: text.titleSmall),
        const SizedBox(height: 8),
        PillSegments(
          labels: StringsFil.rateNames,
          selected: c.ratePreset,
          onSelected: c.chooseRatePreset,
        ),
        const SizedBox(height: 20),
        Text(StringsFil.tono, style: text.titleSmall),
        const SizedBox(height: 8),
        PillSegments(
          labels: StringsFil.pitchNames,
          selected: c.pitchPreset,
          onSelected: c.choosePitchPreset,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-08
class _VoiceCheckStep extends StatelessWidget {
  const _VoiceCheckStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final v = c.voice;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.fact_check, color: AlalayTheme.onPrimary),
          label: const Text(StringsFil.suriin),
          onPressed: c.runVoiceCheck,
        ),
        const SizedBox(height: 16),
        _StatusRow(label: StringsFil.filipinoVoice, value: v.filipinoVoice),
        _StatusRow(
          label: StringsFil.filipinoRecognizer,
          value: v.filipinoRecognizer,
        ),
        _StatusRow(label: StringsFil.offlinePack, value: v.offlinePack),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: context.colors.confirm,
          ),
          icon: AlalayIcon(
            c.testingSpeech ? AlalayGlyph.volume : AlalayGlyph.mic,
            color: AlalayTheme.onPrimary,
          ),
          label: Text(
            c.testingSpeech
                ? StringsFil.nakikinig
                : StringsFil.subukanMagsalita,
          ),
          onPressed: c.testingSpeech ? null : c.testSpeech,
        ),
        if (c.heard.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            ReplyTemplates.speechTestHeard(c.heard),
            style: text.titleMedium,
          ),
        ],
        const SizedBox(height: 16),
        Text(StringsFil.voiceMissingHelp, style: text.bodySmall),
      ],
    );
  }
}

/// Scrolls its child on screen when it first appears, so a question added
/// below the fold (the emergency-size Oo/Hindi) is seen, not just heard.
class _ScrollIntoView extends StatefulWidget {
  const _ScrollIntoView({required this.child});

  final Widget child;

  @override
  State<_ScrollIntoView> createState() => _ScrollIntoViewState();
}

class _ScrollIntoViewState extends State<_ScrollIntoView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        alignment: 1,
        duration: AlalayTheme.motionBase,
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A green check and a sentence, e.g. "Naitala ko na po ang PIN."
class _SavedRow extends StatelessWidget {
  const _SavedRow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space8),
      child: Row(
        children: [
          AlalayIcon(
            AlalayGlyph.check,
            color: context.colors.confirm,
            size: 32,
          ),
          const SizedBox(width: AlalayTheme.space12),
          Expanded(
            child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final bool? value;

  @override
  Widget build(BuildContext context) {
    final (icon, word, color) = switch (value) {
      true => (AlalayGlyph.check, StringsFil.meron, context.colors.confirm),
      false => (AlalayGlyph.close, StringsFil.wala, context.colors.danger),
      null => (
        AlalayGlyph.info,
        StringsFil.hindiPaAlam,
        context.colors.outline,
      ),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AlalayIcon(icon, color: color, size: 32),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              '$label: $word',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------- Medicine schedules (no dose)
class _MedicinesStep extends StatefulWidget {
  const _MedicinesStep();

  @override
  State<_MedicinesStep> createState() => _MedicinesStepState();
}

class _MedicinesStepState extends State<_MedicinesStep> {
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

  Future<void> _add(SetupController c) async {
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
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    final pending = c.pendingMedicine;
    final showForm = _taking || c.schedules.isNotEmpty || pending != null;
    if (!showForm) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _ChoiceCard(
            selected: false,
            semanticLabel: StringsFil.yesTakeMeds,
            onTap: () => setState(() => _taking = true),
            child: Text(
              StringsFil.yesTakeMeds,
              style: _plain(text.titleMedium),
            ),
          ),
          const SizedBox(height: 12),
          _ChoiceCard(
            selected: false,
            semanticLabel: StringsFil.walaAkongGamot,
            onTap: c.skipMedicines,
            child: Text(StringsFil.noMeds, style: _plain(text.titleMedium)),
          ),
        ],
      );
    }
    final suggestion = _times.isEmpty
        ? null
        : SetupController.suggestName(_times);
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
          const SizedBox(height: 20),
        ],
        for (final m in c.schedules)
          ListRow(
            icon: AlalayGlyph.medicine,
            title: m.name,
            subtitle:
                '${m.times.map((t) => _clock(t.hour, t.minute)).join(', ')} · '
                '${m.durationDays == null ? StringsFil.maintenance : '${m.durationDays} ${StringsFil.daysSuffix}'}',
            trailing: IconButton(
              tooltip: StringsFil.removeMedicine,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => c.removeMedicine(m),
            ),
          ),
        const SizedBox(height: 12),
        Text(StringsFil.forWhat, style: text.titleSmall),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final (i, label) in StringsFil.purposeChips.indexed)
              PillChip(
                label: label,
                selected: _purpose == i,
                onTap: () => _choosePurpose(i),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _name,
          style: text.bodyLarge,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: StringsFil.medicineName,
            hintText: StringsFil.medicineNameHint,
            helperText: suggestion == null
                ? null
                : '${StringsFil.medicineNameSuggested}: $suggestion',
            helperMaxLines: 2,
          ),
        ),
        const SizedBox(height: 16),
        Text(StringsFil.whatTime, style: text.titleSmall),
        const SizedBox(height: 8),
        for (var row = 0; row < _slots.length; row += 2) ...[
          Row(
            children: [
              for (var i = row; i < row + 2; i++) ...[
                if (i > row) const SizedBox(width: 8),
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
          const SizedBox(height: 8),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in custom)
              InputChip(
                label: Text(_clock(t.hour, t.minute), style: text.bodyLarge),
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
        const SizedBox(height: 8),
        Text(StringsFil.howLong, style: text.titleSmall),
        const SizedBox(height: 8),
        PillSegments(
          labels: const [StringsFil.continuous, StringsFil.withEndDay],
          selected: _maintenance ? 0 : 1,
          onSelected: (i) => setState(() => _maintenance = i == 0),
        ),
        if (!_maintenance) ...[
          const SizedBox(height: 12),
          TextField(
            controller: _days,
            keyboardType: TextInputType.number,
            style: text.bodyLarge,
            decoration: const InputDecoration(
              labelText: StringsFil.medicineDays,
              hintText: StringsFil.medicineDaysHint,
              suffixText: StringsFil.daysSuffix,
            ),
          ),
        ],
        const SizedBox(height: 12),
        if (c.medicineError != null) ...[
          Text(
            c.medicineError!,
            style: text.bodyLarge?.copyWith(color: context.colors.danger),
          ),
          const SizedBox(height: 12),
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
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(
                  selected ? Icons.check_box : Icons.check_box_outline_blank,
                  color: selected
                      ? AlalayTheme.onAccent
                      : context.colors.outlineSoft,
                ),
                const SizedBox(width: 8),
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
class _PracticeStep extends StatelessWidget {
  const _PracticeStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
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
          _ChoiceCard(
            selected: c.practiceHour == h && c.practiceMinute == m,
            semanticLabel: '$name ${_clock(h, m)}',
            onTap: () => c.setPracticeTime(h, m),
            child: Text(
              '$name · ${StringsFil.clockLabel(DateTime(2000, 1, 1, h, m))}',
              style: _plain(text.titleMedium),
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (custom)
          Text(
            _clock(c.practiceHour, c.practiceMinute),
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
class _FamilyStep extends StatefulWidget {
  const _FamilyStep();

  @override
  State<_FamilyStep> createState() => _FamilyStepState();
}

class _FamilyStepState extends State<_FamilyStep> {
  late final SetupController _c = context.read<SetupController>();
  late final TextEditingController _phone = TextEditingController(
    text: _c.familyPhone,
  );
  late final TextEditingController _familyName = TextEditingController(
    text: _c.familyName,
  );
  late final TextEditingController _yourName = TextEditingController(
    text: _c.yourName,
  );

  @override
  void dispose() {
    _phone.dispose();
    _familyName.dispose();
    _yourName.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          style: text.headlineSmall,
          onChanged: c.setFamilyPhone,
          decoration: InputDecoration(
            labelText: StringsFil.familyPhoneLabel,
            hintText: StringsFil.familyPhoneHint,
            errorText: c.phoneError,
            errorMaxLines: 3,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _familyName,
          style: text.bodyLarge,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setFamilyName,
          decoration: const InputDecoration(labelText: StringsFil.familyName),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _yourName,
          style: text.bodyLarge,
          textCapitalization: TextCapitalization.words,
          onChanged: c.setYourName,
          decoration: const InputDecoration(labelText: StringsFil.yourName),
        ),
        const SizedBox(height: 8),
        Text(StringsFil.namesNote, style: text.bodyMedium),
        const SizedBox(height: 12),
        Text(StringsFil.familyPairingLater, style: text.bodySmall),
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-07
class _PermissionsStep extends StatelessWidget {
  const _PermissionsStep();

  static String labelFor(AppPermission p) => switch (p) {
    AppPermission.camera => StringsFil.permCamera,
    AppPermission.microphone => StringsFil.permMicrophone,
    AppPermission.notifications => StringsFil.permNotifications,
    AppPermission.exactAlarms => StringsFil.permExactAlarms,
    AppPermission.fullScreenAlerts => StringsFil.permFullScreen,
    AppPermission.batteryExemption => StringsFil.permBattery,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final p in AppPermission.values)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(labelFor(p), style: text.titleLarge),
                  const SizedBox(height: 4),
                  Text(SetupController.reasonFor(p), style: text.bodyMedium),
                  const SizedBox(height: 8),
                  if (c.permissionState(p) == PermissionState.granted)
                    const _StatusRow(label: StringsFil.pinayagan, value: true)
                  else ...[
                    const _StatusRow(
                      label: StringsFil.hindiPinayagan,
                      value: false,
                    ),
                    ElevatedButton(
                      onPressed: () => c.requestPermission(p),
                      child: const Text(StringsFil.payagan),
                    ),
                  ],
                  if (c.needsFix == p) ...[
                    const SizedBox(height: 12),
                    Text(
                      ReplyTemplates.permissionDenied,
                      style: text.bodyLarge,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.settings),
                      label: const Text(StringsFil.buksanSettings),
                      onPressed: c.openPhoneSettings,
                    ),
                  ],
                  if (p == AppPermission.batteryExemption) ...[
                    const SizedBox(height: 12),
                    Text(StringsFil.batteryBrandHelp, style: text.bodySmall),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- Done
class _DoneStep extends StatelessWidget {
  const _DoneStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!c.consentAccepted) ...[
          const _StatusRow(label: StringsFil.consentMissing, value: false),
          const SizedBox(height: 12),
        ],
        const LaiBubble(text: StringsFil.doneBubble),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: context.colors.card,
            borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(StringsFil.doneTryLabel, style: text.bodySmall),
              const SizedBox(height: 4),
              Text(
                '“${StringsFil.doneTryPhrase}”',
                style: _plain(text.titleMedium),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
