import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/lai_controller.dart';
import '../../../controllers/profile_controller.dart';
import '../../../controllers/setup_controller.dart';
import '../../../controllers/setup_task_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/offline_model_row.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';
import '../../widgets/time_picker_sheet.dart';
import '../../widgets/alalay_icons.dart';
import 'settings_sections.dart';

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
  bool _openTextSize = false;
  bool _openVoice = false;
  bool _openTheme = false;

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
    final picked = await showAlalayTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: s.practiceHour, minute: s.practiceMinute),
    );
    if (picked != null) await c.setPracticeTime(picked.hour, picked.minute);
  }

  Future<void> _confirmErase(ProfileController c) async {
    final navigator = Navigator.of(context);
    final setup = context.read<SetupController>();
    final tasks = context.read<SetupTaskController>();
    final shell = context.read<ShellController>();
    final lai = context.read<LaiController>();
    if (await c.confirmErase()) {
      setup.reset();
      lai.forget();
      tasks.reset();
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
    Widget label(String t) => SettingsLabel(t);
    return Scaffold(
      body: Column(
        children: [
          // One title in the top row; a second, larger heading repeated it.
          const PageHeader(title: StringsFil.settingsHeading),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutterWide,
                0,
                AlalayTheme.gutterWide,
                AlalayTheme.gutter,
              ),
              children: [
                _AccordionSection(
                  title: 'Laki ng Letra',
                  expanded: _openTextSize,
                  onToggle: () =>
                      setState(() => _openTextSize = !_openTextSize),
                  child: const TextSizePicker(),
                ),
                const SizedBox(height: AlalayTheme.space8),
                _AccordionSection(
                  title: 'Boses ni Lai',
                  expanded: _openVoice,
                  onToggle: () => setState(() => _openVoice = !_openVoice),
                  child: const Column(
                    children: [VoiceSpeedPicker(), VoiceTonePicker()],
                  ),
                ),
                const SizedBox(height: AlalayTheme.space8),
                _AccordionSection(
                  title: 'Itsura ng App',
                  expanded: _openTheme,
                  onToggle: () => setState(() => _openTheme = !_openTheme),
                  child: const ThemePicker(),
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
                const OfflineModelRow(),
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
                    children: const [ConsentText()],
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

class _AccordionSection extends StatelessWidget {
  const _AccordionSection({
    required this.title,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final String title;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
      child: Column(
        children: [
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(AlalayTheme.radiusCard),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlalayTheme.space16,
                vertical: AlalayTheme.space12,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: text.titleMedium)),
                  AnimatedRotation(
                    turns: expanded ? 0.25 : 0.0,
                    duration: const Duration(milliseconds: 200),
                    curve: Curves.easeInOut,
                    child: const AlalayIcon(
                      AlalayGlyph.chevronRight,
                      size: AlalayTheme.chevronSm,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: expanded
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AlalayTheme.space12,
                      0,
                      AlalayTheme.space12,
                      AlalayTheme.space12,
                    ),
                    child: child,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
