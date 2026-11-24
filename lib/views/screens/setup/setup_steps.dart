import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_controller.dart';
import '../../../models/app_permission.dart';
import '../../../models/app_settings.dart';
import '../../../models/medicine.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/confirm_card.dart';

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

/// A large choice card with a check mark when selected (never colour only).
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.selected,
    required this.onTap,
    required this.child,
    required this.semanticLabel,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: semanticLabel,
      excludeSemantics: true,
      child: Card(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: selected ? AlalayTheme.primary : AlalayTheme.outline,
            width: selected ? 5 : 2,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlalayTheme.minButtonHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(child: child),
                  Icon(
                    selected ? Icons.check_circle : Icons.circle_outlined,
                    color: selected ? AlalayTheme.primary : AlalayTheme.outline,
                    size: 36,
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

// ---------------------------------------------------------------- SU-01
class _LanguageStep extends StatelessWidget {
  const _LanguageStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final current = c.settings.language;
    final style = Theme.of(context).textTheme.headlineSmall;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (lang, label) in const [
          (AppLanguage.filipino, StringsFil.langFilipino),
          (AppLanguage.english, StringsFil.langEnglish),
        ]) ...[
          _ChoiceCard(
            selected: current == lang,
            semanticLabel: label,
            onTap: () => c.chooseLanguage(lang),
            child: Text(label, style: style),
          ),
          const SizedBox(height: 12),
        ],
        if (current == AppLanguage.english)
          Text(
            StringsFil.englishNote,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-06
class _ConsentStep extends StatelessWidget {
  const _ConsentStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(StringsFil.consentBody, style: text.bodyLarge),
        const SizedBox(height: 12),
        Text(StringsFil.consentFormNote, style: text.bodySmall),
        const SizedBox(height: 20),
        _ChoiceCard(
          selected: c.consentAccepted,
          semanticLabel: StringsFil.consentAgree,
          onTap: () => c.setConsent(!c.consentAccepted),
          child: Text(StringsFil.consentAgree, style: text.titleLarge),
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

  Future<void> _savePin(SetupController c) async {
    if (await c.savePin(_pin.text, _again.text)) {
      _pin.clear();
      _again.clear();
    }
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
          onTap: () => c.setSharedPhone(false),
          child: Text(StringsFil.ownPhone, style: text.titleLarge),
        ),
        const SizedBox(height: 12),
        _ChoiceCard(
          selected: c.sharedPhone,
          semanticLabel: StringsFil.sharedPhone,
          onTap: () => c.setSharedPhone(true),
          child: Text(StringsFil.sharedPhone, style: text.titleLarge),
        ),
        if (c.sharedPhone) ...[
          const SizedBox(height: 20),
          if (c.fingerprintAvailable != false) ...[
            _ChoiceCard(
              selected: c.lockMethod == LockMethod.fingerprint,
              semanticLabel: StringsFil.lockFingerprint,
              onTap: () => c.chooseLock(LockMethod.fingerprint),
              child: Text(StringsFil.lockFingerprint, style: text.titleMedium),
            ),
            const SizedBox(height: 12),
          ],
          _ChoiceCard(
            selected: c.lockMethod == LockMethod.pin,
            semanticLabel: StringsFil.lockPinOnly,
            onTap: () => c.chooseLock(LockMethod.pin),
            child: Text(StringsFil.lockPinOnly, style: text.titleMedium),
          ),
          if (c.lockMethod != LockMethod.none) ...[
            const SizedBox(height: 16),
            if (c.pinSet)
              const _StatusRow(label: ReplyTemplates.pinSaved, value: true)
            else ...[
              TextField(
                controller: _pin,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                style: text.headlineSmall,
                decoration: const InputDecoration(
                  labelText: StringsFil.pinLabel,
                ),
              ),
              TextField(
                controller: _again,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 4,
                style: text.headlineSmall,
                decoration: InputDecoration(
                  labelText: StringsFil.pinAgainLabel,
                  errorText: c.pinError,
                  errorMaxLines: 3,
                ),
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: () => _savePin(c),
                child: const Text(StringsFil.saveLabel),
              ),
            ],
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
    // Each sample is drawn at its own absolute size, ignoring the current
    // text scale, so the senior compares true sizes.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final size in SetupController.readingOptions) ...[
            _ChoiceCard(
              selected: chosen == size,
              semanticLabel: '${StringsFil.readingSample}, laki ${size}x',
              onTap: () => c.chooseTextSize(size),
              child: Text(
                StringsFil.readingSample,
                style: base.copyWith(fontSize: base.fontSize! * size),
              ),
            ),
            const SizedBox(height: 12),
          ],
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
    String percent(double v, double min, double max) =>
        '${(((v - min) / (max - min)) * 100).round()}%';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.volume_up, color: AlalayTheme.onPrimary),
          label: const Text(StringsFil.pakinggan),
          onPressed: c.playSample,
        ),
        const SizedBox(height: 20),
        _Adjuster(
          label: StringsFil.lakas,
          value: percent(s.volume, 0, 1),
          lessLabel: StringsFil.hinaan,
          moreLabel: StringsFil.lakasan,
          onLess: c.softer,
          onMore: c.louder,
        ),
        _Adjuster(
          label: StringsFil.bilis,
          value: percent(
            s.speechRate,
            AppSettings.minSpeechRate,
            AppSettings.maxSpeechRate,
          ),
          lessLabel: StringsFil.bagalan,
          moreLabel: StringsFil.bilisan,
          onLess: c.slower,
          onMore: c.faster,
        ),
        _Adjuster(
          label: StringsFil.tono,
          value: percent(s.pitch, AppSettings.minPitch, AppSettings.maxPitch),
          lessLabel: StringsFil.babaan,
          moreLabel: StringsFil.taasan,
          onLess: c.lowerPitch,
          onMore: c.higherPitch,
        ),
      ],
    );
  }
}

class _Adjuster extends StatelessWidget {
  const _Adjuster({
    required this.label,
    required this.value,
    required this.lessLabel,
    required this.moreLabel,
    required this.onLess,
    required this.onMore,
  });

  final String label;
  final String value;
  final String lessLabel;
  final String moreLabel;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$label: $value',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AlalayTheme.minButtonHeight),
                  ),
                  icon: const Icon(Icons.remove),
                  label: Text(lessLabel),
                  onPressed: onLess,
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, AlalayTheme.minButtonHeight),
                  ),
                  icon: const Icon(Icons.add),
                  label: Text(moreLabel),
                  onPressed: onMore,
                ),
              ],
            ),
          ],
        ),
      ),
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
          style: ElevatedButton.styleFrom(backgroundColor: AlalayTheme.confirm),
          icon: Icon(
            c.testingSpeech ? Icons.hearing : Icons.mic,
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

class _StatusRow extends StatelessWidget {
  const _StatusRow({required this.label, required this.value});

  final String label;
  final bool? value;

  @override
  Widget build(BuildContext context) {
    final (icon, word, color) = switch (value) {
      true => (Icons.check_circle, StringsFil.meron, AlalayTheme.confirm),
      false => (Icons.cancel, StringsFil.wala, AlalayTheme.danger),
      null => (Icons.help_outline, StringsFil.hindiPaAlam, AlalayTheme.outline),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 32),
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
  final TextEditingController _name = TextEditingController();
  final TextEditingController _days = TextEditingController();
  final List<DailyTime> _times = [];
  bool _maintenance = false;

  @override
  void dispose() {
    _name.dispose();
    _days.dispose();
    super.dispose();
  }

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
        _maintenance = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    final pending = c.pendingMedicine;
    final suggestion = _times.isEmpty
        ? null
        : SetupController.suggestName(_times);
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
        if (c.schedules.isEmpty)
          Text(StringsFil.noMedicinesYet, style: text.bodyLarge)
        else
          for (final m in c.schedules)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                title: Text(m.name, style: text.titleLarge),
                subtitle: Text(
                  '${m.times.map((t) => _clock(t.hour, t.minute)).join(', ')}\n'
                  '${m.durationDays == null ? StringsFil.maintenance : '${m.durationDays} ${StringsFil.daysSuffix}'}',
                  style: text.bodyLarge,
                ),
                trailing: IconButton(
                  tooltip: StringsFil.removeMedicine,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => c.removeMedicine(m),
                ),
              ),
            ),
        const SizedBox(height: 20),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in _times)
              InputChip(
                label: Text(_clock(t.hour, t.minute), style: text.bodyLarge),
                deleteButtonTooltipMessage: StringsFil.removeTime,
                onDeleted: () => setState(() => _times.remove(t)),
              ),
          ],
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule),
          label: const Text(StringsFil.addTime),
          onPressed: _pickTime,
        ),
        const SizedBox(height: 16),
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
        _ChoiceCard(
          selected: _maintenance,
          semanticLabel: StringsFil.maintenance,
          onTap: () => setState(() => _maintenance = !_maintenance),
          child: Text(StringsFil.maintenance, style: text.titleMedium),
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
            style: text.bodyLarge?.copyWith(color: AlalayTheme.danger),
          ),
          const SizedBox(height: 12),
        ],
        ElevatedButton.icon(
          icon: const Icon(Icons.add, color: AlalayTheme.onPrimary),
          label: const Text(StringsFil.addMedicine),
          onPressed: pending == null ? () => _add(c) : null,
        ),
        if (c.schedules.isEmpty && pending == null) ...[
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: c.skipMedicines,
            child: const Text(StringsFil.walaAkongGamot),
          ),
        ],
      ],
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(StringsFil.practiceTime, style: text.titleMedium),
        const SizedBox(height: 8),
        Text(
          _clock(c.practiceHour, c.practiceMinute),
          style: text.headlineSmall,
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule),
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
            labelText: StringsFil.familyPhone,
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
    Widget line(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Text('$label: $value', style: text.bodyLarge),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!c.consentAccepted)
          const _StatusRow(label: StringsFil.consentMissing, value: false)
        else
          const _StatusRow(label: StringsFil.setupConsentTitle, value: true),
        line(
          StringsFil.summaryPhone,
          c.sharedPhone ? StringsFil.sharedPhone : StringsFil.ownPhone,
        ),
        line(
          StringsFil.summaryMedicines,
          c.schedules.isEmpty
              ? StringsFil.wala
              : c.schedules.map((m) => m.name).join(', '),
        ),
        line(
          StringsFil.summaryPractice,
          _clock(c.practiceHour, c.practiceMinute),
        ),
        line(
          StringsFil.summaryFamily,
          c.familyPhone.isEmpty ? StringsFil.wala : c.familyPhone,
        ),
      ],
    );
  }
}
