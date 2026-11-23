import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_controller.dart';
import '../../../models/app_settings.dart';
import '../../../models/medicine_entry.dart';
import '../../../models/app_permission.dart';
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
    SetupStep.reading => const _ReadingStep(),
    SetupStep.listening => const _ListeningStep(),
    SetupStep.voiceCheck => const _VoiceCheckStep(),
    SetupStep.medicines => const _MedicinesStep(),
    SetupStep.practiceFamily => const _PracticeFamilyStep(),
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
          Text(StringsFil.englishNote, style: Theme.of(context).textTheme.bodyMedium),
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
          value: percent(s.speechRate, AppSettings.minSpeechRate,
              AppSettings.maxSpeechRate),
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
            Text('$label: $value', style: Theme.of(context).textTheme.titleLarge),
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
            c.testingSpeech ? StringsFil.nakikinig : StringsFil.subukanMagsalita,
          ),
          onPressed: c.testingSpeech ? null : c.testSpeech,
        ),
        if (c.heard.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(ReplyTemplates.speechTestHeard(c.heard), style: text.titleMedium),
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

// ---------------------------------------------------------------- SU-04
class _MedicinesStep extends StatefulWidget {
  const _MedicinesStep();

  @override
  State<_MedicinesStep> createState() => _MedicinesStepState();
}

class _MedicinesStepState extends State<_MedicinesStep> {
  final TextEditingController _name = TextEditingController();
  final List<DailyTime> _times = [];

  @override
  void dispose() {
    _name.dispose();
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
    final proposed = await c.proposeMedicine(_name.text, List.of(_times));
    if (proposed && mounted) {
      setState(() {
        _name.clear();
        _times.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    final pending = c.pendingMedicine;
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
        if (c.medicines.isEmpty)
          Text(StringsFil.noMedicines, style: text.bodyLarge)
        else
          for (final m in c.medicines)
            Card(
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                title: Text(m.name, style: text.titleLarge),
                subtitle: Text(
                  m.times.map((t) => _clock(t.hour, t.minute)).join(', '),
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
        TextField(
          controller: _name,
          style: text.bodyLarge,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: StringsFil.medicineName,
            hintText: StringsFil.medicineNameHint,
          ),
        ),
        const SizedBox(height: 12),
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
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-05
class _PracticeFamilyStep extends StatefulWidget {
  const _PracticeFamilyStep();

  @override
  State<_PracticeFamilyStep> createState() => _PracticeFamilyStepState();
}

class _PracticeFamilyStepState extends State<_PracticeFamilyStep> {
  late final TextEditingController _phone = TextEditingController(
    text: context.read<SetupController>().familyPhone,
  );

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickTime(SetupController c) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: c.practiceHour, minute: c.practiceMinute),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked != null) c.setPracticeTime(picked.hour, picked.minute);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(StringsFil.practiceTime, style: text.titleMedium),
        const SizedBox(height: 8),
        Text(_clock(c.practiceHour, c.practiceMinute), style: text.headlineSmall),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          icon: const Icon(Icons.schedule),
          label: const Text(StringsFil.changeTime),
          onPressed: () => _pickTime(c),
        ),
        const SizedBox(height: 28),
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
                    Text(ReplyTemplates.permissionDenied, style: text.bodyLarge),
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
          _StatusRow(label: StringsFil.consentMissing, value: false)
        else
          const _StatusRow(label: StringsFil.setupConsentTitle, value: true),
        line(
          StringsFil.summaryMedicines,
          c.medicines.isEmpty
              ? StringsFil.wala
              : c.medicines.map((m) => m.name).join(', '),
        ),
        line(StringsFil.summaryPractice, _clock(c.practiceHour, c.practiceMinute)),
        line(StringsFil.summaryFamily, c.familyPhone),
      ],
    );
  }
}
