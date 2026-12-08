import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/app_config.dart';
import '../../../config/theme.dart';
import '../../../controllers/lai_controller.dart';
import '../../../controllers/profile_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../models/app_settings.dart';
import '../../../controllers/setup_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';
import '../../widgets/pill_segments.dart';
import '../../widgets/alalay_icons.dart';

/// "Mga setting" (Settings-Light.png): text size, voice, switches, practice
/// time, the family number, privacy and "Burahin lahat". Opened from Profile.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with WidgetsBindingObserver {
  final TextEditingController _phone = TextEditingController();
  late final ProfileController _profile = context.read<ProfileController>();
  String? _shownPhone;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _profile.load();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _profile.relock();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _profile.relock(notify: false);
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickPracticeTime(ProfileController c) async {
    final s = c.settings;
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.practiceHour, minute: s.practiceMinute),
      initialEntryMode: TimePickerEntryMode.input,
    );
    if (picked != null) await c.setPracticeTime(picked.hour, picked.minute);
  }

  Future<void> _confirmErase(ProfileController c) async {
    final navigator = Navigator.of(context);
    final setup = context.read<SetupController>();
    final shell = context.read<ShellController>();
    final lai = context.read<LaiController>();
    if (await c.confirmErase()) {
      setup.reset();
      lai.forget();
      shell.select(AppTab.home);
      navigator.pushNamedAndRemoveUntil(AppRoutes.setup, (_) => false);
    }
  }

  void _onVersionTap(ProfileController c) {
    if (c.tapVersion()) Navigator.of(context).pushNamed(AppRoutes.researcher);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final s = c.settings;
    final text = Theme.of(context).textTheme;
    final savedPhone = c.family.familyPhone ?? '';
    if (_shownPhone != savedPhone) {
      _shownPhone = savedPhone;
      _phone.text = savedPhone;
    }
    final eraseQuestion = switch (c.eraseStep) {
      EraseStep.none => null,
      EraseStep.first => ReplyTemplates.eraseConfirm1,
      EraseStep.second => ReplyTemplates.eraseConfirm2,
    };
    Widget label(String t) => Padding(
      padding: const EdgeInsets.only(
        top: AlalayTheme.space20,
        bottom: AlalayTheme.space8,
      ),
      child: Text(t, style: text.titleMedium),
    );
    // "A" in four sizes: the picker shows what each size looks like.
    final letterSizes = [
      for (final f in const [0.9, 1.1, 1.3, 1.7]) f,
    ];
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(
            title: StringsFil.settingsTitle,
            heading: StringsFil.settingsHeading,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutterWide,
                0,
                AlalayTheme.gutterWide,
                AlalayTheme.gutter,
              ),
              children: [
                CaptionView(
                  text: c.caption,
                  speaking: c.isSpeaking,
                  onRepeat: c.repeatCaption,
                  onSlower: c.repeatSlower,
                ),
                label(StringsFil.settingsText),
                PillSegments(
                  labels: StringsFil.textPresetNames,
                  selected: c.textPreset,
                  onSelected: c.setTextPreset,
                  children: [
                    for (final f in letterSizes)
                      // Colour comes from the segment (ink on yellow).
                      Text(
                        'A',
                        style: TextStyle(
                          fontSize: 15 * f,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                  ],
                ),
                // The emergency size stretches every screen: ask first.
                if (c.pendingEmergencyText) ...[
                  const SizedBox(height: AlalayTheme.space12),
                  ConfirmCard(
                    question: ReplyTemplates.largestTextConfirm,
                    onYes: c.confirmEmergencyText,
                    onNo: c.cancelEmergencyText,
                  ),
                ],
                label(StringsFil.settingsVoiceSpeed),
                PillSegments(
                  labels: StringsFil.rateNames,
                  selected: c.ratePreset,
                  onSelected: c.setRatePreset,
                ),
                label(StringsFil.settingsTheme),
                PillSegments(
                  labels: StringsFil.themeNames,
                  selected: s.themeMode.index,
                  onSelected: (i) => c.setThemeMode(AppThemeMode.values[i]),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: AlalayTheme.space8),
                  child: Text(
                    StringsFil.themeHint,
                    style: text.bodySmall?.copyWith(
                      color: context.colors.inkMuted,
                    ),
                  ),
                ),
                label(StringsFil.settingsVoiceTone),
                PillSegments(
                  labels: StringsFil.pitchNames,
                  selected: c.pitchPreset,
                  onSelected: c.setPitchPreset,
                ),
                const SizedBox(height: AlalayTheme.space8),
                _SwitchRow(
                  title: StringsFil.settingsVibration,
                  hint: StringsFil.settingsVibrationHint,
                  value: s.vibrationEnabled,
                  onChanged: c.setVibration,
                ),
                _SwitchRow(
                  title: StringsFil.settingsAutoSave,
                  hint: StringsFil.settingsAutoSaveHint,
                  value: s.autoSave,
                  onChanged: c.setAutoSave,
                ),
                _SwitchRow(
                  title: StringsFil.settingsOnlineAi,
                  hint: StringsFil.settingsOnlineAiHint,
                  value: s.onlineAi,
                  onChanged: c.setOnlineAi,
                ),
                const _OfflineModelRow(),
                ListRow(
                  icon: AlalayGlyph.bell,
                  title: StringsFil.settingsPractice,
                  subtitle: ReplyTemplates.clockPhrase(
                    DateTime(2000, 1, 1, s.practiceHour, s.practiceMinute),
                  ),
                  trailing: const AlalayIcon(AlalayGlyph.chevronRight),
                  onTap: () => _pickPracticeTime(c),
                ),
                if (c.locked) ...[
                  label(StringsFil.lockedTitle),
                  LockGate(
                    shrinkWrap: true,
                    showFingerprint: c.canUseFingerprint,
                    onFingerprint: c.unlockWithFingerprint,
                    onPin: c.unlockWithPin,
                  ),
                ] else ...[
                  label(StringsFil.settingsFamilyPhone),
                  TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    style: text.bodyLarge,
                    decoration: InputDecoration(
                      hintText: StringsFil.familyPhoneHint,
                      errorText: c.phoneError,
                      errorMaxLines: 3,
                    ),
                  ),
                  const SizedBox(height: AlalayTheme.space8),
                  ElevatedButton(
                    onPressed: () => c.saveFamilyPhone(_phone.text),
                    child: const Text(StringsFil.saveLabel),
                  ),
                  label(StringsFil.settingsPrivacy),
                  ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      StringsFil.setupConsentTitle,
                      style: text.titleMedium,
                    ),
                    children: [
                      Text(StringsFil.consentBody, style: text.bodyLarge),
                    ],
                  ),
                  const SizedBox(height: AlalayTheme.space16),
                  if (eraseQuestion != null)
                    ConfirmCard(
                      question: eraseQuestion,
                      onYes: () => _confirmErase(c),
                      onNo: c.cancelErase,
                    )
                  else
                    OutlinedButton.icon(
                      style: AlalayTheme.dangerOutlined(context),
                      icon: const Icon(Icons.delete_forever),
                      label: const Text(StringsFil.burahinLahat),
                      onPressed: c.startErase,
                    ),
                ],
                const SizedBox(height: AlalayTheme.space24),
                Semantics(
                  excludeSemantics: true,
                  child: InkWell(
                    onTap: () => _onVersionTap(c),
                    child: Padding(
                      padding: const EdgeInsets.all(AlalayTheme.space16),
                      child: Text(
                        '${StringsFil.appName} · ${StringsFil.version} '
                        '${StringsFil.appVersion}',
                        textAlign: TextAlign.center,
                        style: text.bodySmall,
                      ),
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
}

/// "Offline na Lai": download, progress, ready and remove for the on-device
/// model. Hidden when this build has no model to download.
class _OfflineModelRow extends StatefulWidget {
  const _OfflineModelRow();

  @override
  State<_OfflineModelRow> createState() => _OfflineModelRowState();
}

class _OfflineModelRowState extends State<_OfflineModelRow> {
  bool _asking = false;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SettingsController>();
    if (!c.modelAvailable) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final mb = (AppConfig.localModelBytes / 1000000).round();
    final Widget action;
    if (c.modelDownloading) {
      action = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: StringsFil.offlineModelTitle,
            value: '${(c.modelProgress * 100).round()}%',
            child: LinearProgressIndicator(value: c.modelProgress),
          ),
          const SizedBox(height: AlalayTheme.space8),
          OutlinedButton(
            onPressed: c.cancelModelDownload,
            child: const Text(StringsFil.offlineModelCancel),
          ),
        ],
      );
    } else if (c.modelInstalled) {
      action = _asking
          ? ConfirmCard(
              question: StringsFil.offlineModelRemoveQuestion,
              onYes: () {
                setState(() => _asking = false);
                c.removeModel();
              },
              onNo: () => setState(() => _asking = false),
            )
          : OutlinedButton(
              style: AlalayTheme.dangerOutlined(context),
              onPressed: () => setState(() => _asking = true),
              child: const Text(StringsFil.offlineModelRemove),
            );
    } else {
      action = ElevatedButton(
        onPressed: c.downloadModel,
        child: const Text(StringsFil.offlineModelDownload),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(StringsFil.offlineModelTitle, style: text.titleSmall),
          Text(
            c.modelInstalled
                ? StringsFil.offlineModelReady
                : '${StringsFil.offlineModelHint}'
                      '${mb > 0 ? ' ${StringsFil.offlineModelSize(mb)}.' : ''}',
            style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
          ),
          if (c.modelFailed)
            Text(
              StringsFil.offlineModelFailed,
              style: text.bodySmall?.copyWith(color: context.colors.danger),
            ),
          const SizedBox(height: AlalayTheme.space8),
          action,
        ],
      ),
    );
  }
}

/// Title and hint on the left, the switch on the right, a hairline under.
/// The whole row toggles, so the tap area is large.
class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.hint,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: context.colors.divider)),
      ),
      child: SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(title, style: text.titleSmall),
        subtitle: Text(
          hint,
          style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
