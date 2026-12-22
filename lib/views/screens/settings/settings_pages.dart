import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/profile_controller.dart';
import '../../../controllers/setup_task_controller.dart';
import '../../../models/app_settings.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';
import '../setup_task/task_bodies.dart';
import 'settings_sections.dart';

/// The one-topic Settings pages opened from the rows on Profile. Each shows
/// only its own controls; "Lahat ng setting" still opens the full page.

/// Title and back disc over a scrolling list, as on the full Settings page.
class _SettingsPage extends StatelessWidget {
  const _SettingsPage({
    required this.title,
    required this.children,
    this.footer,
  });

  final String title;
  final List<Widget> children;

  /// Pinned under the list (the Lock page's I-save button).
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          PageHeader(title: title),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutterWide,
                0,
                AlalayTheme.gutterWide,
                AlalayTheme.gutter,
              ),
              children: children,
            ),
          ),
          ?footer,
        ],
      ),
    );
  }
}

/// "Laki ng letra" (SE-01).
class TextSizeSettingsScreen extends StatelessWidget {
  const TextSizeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SettingsPage(
    title: StringsFil.settingsText,
    children: [TextSizePicker()],
  );
}

/// "Boses ni Lai": speed and tone (SE-01). Every spoken reply uses them,
/// so they apply to Lai and Magsalita alike.
class VoiceSettingsScreen extends StatelessWidget {
  const VoiceSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SettingsPage(
    title: StringsFil.settingsVoiceName,
    children: [VoiceSpeedPicker(), VoiceTonePicker()],
  );
}

/// "Itsura ng app": light, dark or follow the phone.
class ThemeSettingsScreen extends StatelessWidget {
  const ThemeSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SettingsPage(
    title: StringsFil.settingsTheme,
    children: [ThemePicker()],
  );
}

/// "Terms at Privacy": the full consent agreement.
class PrivacySettingsScreen extends StatelessWidget {
  const PrivacySettingsScreen({super.key});

  @override
  Widget build(BuildContext context) => const _SettingsPage(
    title: StringsFil.settingsTerms,
    children: [SettingsLabel(StringsFil.setupConsentTitle), ConsentText()],
  );
}

/// "Lock ng Library": own or shared phone, the PIN and the fingerprint.
/// The same form as the Home "phone lock" card. When a lock is already on,
/// it must be unlocked first, so nobody else can switch it off.
class LockSettingsScreen extends StatefulWidget {
  const LockSettingsScreen({super.key});

  @override
  State<LockSettingsScreen> createState() => _LockSettingsScreenState();
}

class _LockSettingsScreenState extends State<LockSettingsScreen>
    with WidgetsBindingObserver {
  // Read in initState, not lazily: when the page is left while still locked,
  // the first use would be in dispose, where context can no longer be read.
  late final ProfileController _profile;
  late final SetupTaskController _task;
  bool _opened = false;

  @override
  void initState() {
    super.initState();
    _profile = context.read<ProfileController>();
    _task = context.read<SetupTaskController>();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _profile.load();
      if (mounted && !_profile.locked) _openForm();
    });
  }

  void _openForm() {
    if (_opened) return;
    _opened = true;
    _task.open(SetupTask.phoneLock);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) _profile.relock();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    if (_task.active == SetupTask.phoneLock) _task.close(notify: false);
    _profile.relock(notify: false);
    super.dispose();
  }

  Future<bool> _unlocked(Future<bool> attempt) async {
    final ok = await attempt;
    if (ok && mounted) _openForm();
    return ok;
  }

  Future<void> _save() async {
    final navigator = Navigator.of(context);
    if (await _task.finish()) {
      await _profile.load();
      navigator.pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileController>();
    final c = context.watch<SetupTaskController>();
    final locked = profile.locked;
    final ready = !locked && c.active == SetupTask.phoneLock && !c.loading;
    return _SettingsPage(
      title: StringsFil.settingsLock,
      footer: locked
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: context.colors.background,
                border: Border(top: BorderSide(color: context.colors.card)),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AlalayTheme.gutter,
                    AlalayTheme.space12,
                    AlalayTheme.gutter,
                    AlalayTheme.space12,
                  ),
                  child: ElevatedButton(
                    onPressed: ready && c.canFinish ? _save : null,
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(StringsFil.saveLabel, maxLines: 1),
                    ),
                  ),
                ),
              ),
            ),
      children: [
        if (locked) ...[
          const SettingsLabel(StringsFil.lockedTitle),
          LockGate(
            shrinkWrap: true,
            showFingerprint: profile.canUseFingerprint,
            onFingerprint: () => _unlocked(profile.unlockWithFingerprint()),
            onPin: (pin) => _unlocked(profile.unlockWithPin(pin)),
          ),
        ] else ...[
          const SizedBox(height: AlalayTheme.space12),
          // The form's spoken instruction stays on the page.
          CaptionView(
            text: c.caption,
            speaking: c.isSpeaking,
            action: c.captionAction,
            onTap: c.tapCaption,
          ),
          const SizedBox(height: AlalayTheme.space20),
          if (ready)
            const PhoneLockTaskBody()
          else
            const Center(child: CircularProgressIndicator()),
        ],
      ],
    );
  }
}
