import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/profile_controller.dart';
import '../../../controllers/setup_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/confirm_card.dart';
import '../../widgets/icon_disc.dart';
import '../../widgets/page_header.dart';

/// Profile: comfort settings at any time, the online-AI and auto-save
/// switches, the family number, the privacy text and "Burahin lahat".
/// Seven taps on the version label open the hidden researcher screen.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _phone = TextEditingController();
  String? _shownPhone;

  @override
  void dispose() {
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
    if (await c.confirmErase()) {
      setup.reset();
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

    return Scaffold(
      body: Column(
        children: [
          const PageHeader(
            title: '',
            heading: StringsFil.profileTitle,
            showBack: false,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutter,
                AlalayTheme.space8,
                AlalayTheme.gutter,
                AlalayTheme.gutter + AlalayTheme.laiRaise,
              ),
              children: [
                CaptionView(
                  text: c.caption,
                  speaking: c.isSpeaking,
                  onRepeat: c.repeatCaption,
                  onSlower: c.repeatSlower,
                ),
                if (c.caption.isNotEmpty) const SizedBox(height: 16),
                _Section(
                  icon: Icons.text_fields,
                  title: StringsFil.settingsText,
                  child: _PlusMinus(
                    value: '${(s.textSize * 100).round()}%',
                    lessLabel: StringsFil.paliitin,
                    moreLabel: StringsFil.palakihin,
                    lessIcon: Icons.text_decrease,
                    moreIcon: Icons.text_increase,
                    onLess: c.smallerText,
                    onMore: c.biggerText,
                  ),
                ),
                _Section(
                  icon: Icons.record_voice_over,
                  title: '${StringsFil.settingsVoice}: ${StringsFil.bilis}',
                  child: _PlusMinus(
                    value: '${(s.speechRate * 100).round()}',
                    lessLabel: StringsFil.bagalan,
                    moreLabel: StringsFil.bilisan,
                    onLess: c.slowerVoice,
                    onMore: c.fasterVoice,
                  ),
                ),
                _Section(
                  icon: Icons.graphic_eq,
                  title: '${StringsFil.settingsVoice}: ${StringsFil.tono}',
                  child: _PlusMinus(
                    value: '${(s.pitch * 100).round()}',
                    lessLabel: StringsFil.babaan,
                    moreLabel: StringsFil.taasan,
                    onLess: c.lowerPitch,
                    onMore: c.higherPitch,
                  ),
                ),
                _SwitchCard(
                  icon: Icons.vibration,
                  title: StringsFil.settingsVibration,
                  value: s.vibrationEnabled,
                  onChanged: c.setVibration,
                ),
                _SwitchCard(
                  icon: Icons.save_outlined,
                  title: StringsFil.settingsAutoSave,
                  hint: StringsFil.settingsAutoSaveHint,
                  value: s.autoSave,
                  onChanged: c.setAutoSave,
                ),
                _SwitchCard(
                  icon: Icons.cloud_outlined,
                  title: StringsFil.settingsOnlineAi,
                  hint: StringsFil.settingsOnlineAiHint,
                  value: s.onlineAi,
                  onChanged: c.setOnlineAi,
                ),
                _Section(
                  icon: Icons.alarm,
                  title: StringsFil.settingsPractice,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        ReplyTemplates.clockPhrase(
                          DateTime(
                            2000,
                            1,
                            1,
                            s.practiceHour,
                            s.practiceMinute,
                          ),
                        ),
                        style: text.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.schedule),
                        label: const Text(StringsFil.changeTime),
                        onPressed: () => _pickPracticeTime(c),
                      ),
                    ],
                  ),
                ),
                _Section(
                  icon: Icons.phone,
                  title: StringsFil.settingsFamilyPhone,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        style: text.headlineSmall,
                        decoration: InputDecoration(
                          hintText: StringsFil.familyPhoneHint,
                          errorText: c.phoneError,
                          errorMaxLines: 3,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ElevatedButton(
                        onPressed: () => c.saveFamilyPhone(_phone.text),
                        child: const Text(StringsFil.saveLabel),
                      ),
                    ],
                  ),
                ),
                _Section(
                  icon: Icons.lock_outline,
                  title: StringsFil.settingsPrivacy,
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    title: Text(
                      StringsFil.setupConsentTitle,
                      style: text.titleMedium,
                    ),
                    children: [
                      Text(StringsFil.consentBody, style: text.bodyLarge),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (eraseQuestion != null)
                  ConfirmCard(
                    question: eraseQuestion,
                    onYes: () => _confirmErase(c),
                    onNo: c.cancelErase,
                  )
                else
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AlalayTheme.danger,
                      side: const BorderSide(
                        color: AlalayTheme.danger,
                        width: AlalayTheme.borderThin,
                      ),
                    ),
                    icon: const Icon(Icons.delete_forever),
                    label: const Text(StringsFil.burahinLahat),
                    onPressed: c.startErase,
                  ),
                const SizedBox(height: 24),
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

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: AlalayTheme.space12),
    child: Padding(
      padding: const EdgeInsets.all(AlalayTheme.space16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              IconDisc(icon: icon, soft: true, size: AlalayTheme.headerBar),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

class _PlusMinus extends StatelessWidget {
  const _PlusMinus({
    required this.value,
    required this.lessLabel,
    required this.moreLabel,
    required this.onLess,
    required this.onMore,
    this.lessIcon = Icons.remove,
    this.moreIcon = Icons.add,
  });

  final String value;
  final String lessLabel;
  final String moreLabel;
  final IconData lessIcon;
  final IconData moreIcon;
  final VoidCallback onLess;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            PillButton(icon: lessIcon, label: lessLabel, onPressed: onLess),
            PillButton(icon: moreIcon, label: moreLabel, onPressed: onMore),
          ],
        ),
      ],
    );
  }
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.hint,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: SwitchListTile(
        contentPadding: const EdgeInsets.all(AlalayTheme.space12),
        secondary: IconDisc(
          icon: icon,
          soft: true,
          size: AlalayTheme.headerBar,
        ),
        title: Text(title, style: text.titleMedium),
        // The state is written out, so it never depends on colour.
        subtitle: Text(
          [value ? StringsFil.naka : StringsFil.hindiNaka, ?hint].join('\n'),
          style: text.bodySmall,
        ),
        value: value,
        onChanged: onChanged,
      ),
    );
  }
}
