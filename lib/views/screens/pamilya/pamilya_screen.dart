import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/profile_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/lock_gate.dart';
import '../../widgets/page_header.dart';
import '../../widgets/alalay_icons.dart';

/// Pamilya: the saved family contact and the urgent-alert switch. Pairing
/// and sharing reminders with a family app need a server that does not
/// exist yet, so this screen says so instead of pretending.
class PamilyaScreen extends StatefulWidget {
  const PamilyaScreen({super.key});

  @override
  State<PamilyaScreen> createState() => _PamilyaScreenState();
}

class _PamilyaScreenState extends State<PamilyaScreen>
    with WidgetsBindingObserver {
  late final ProfileController _profile = context.read<ProfileController>();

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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final text = Theme.of(context).textTheme;
    final link = c.family;
    final name = (link.memberName ?? '').trim();
    final phone = (link.familyPhone ?? '').trim();
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: StringsFil.pamilyaTitle,
            heading: c.locked
                ? StringsFil.lockedTitle
                : (name.isEmpty ? StringsFil.pamilyaNoContact : name),
            subtitle: c.locked
                ? StringsFil.lockSubtitle
                : StringsFil.pairedWith(link.pairingId == null ? null : name),
          ),
          Expanded(
            child: c.locked
                ? LockGate(
                    showFingerprint: c.canUseFingerprint,
                    onFingerprint: c.unlockWithFingerprint,
                    onPin: c.unlockWithPin,
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(
                      AlalayTheme.gutterWide,
                      AlalayTheme.space8,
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
                      NoteBox(
                        icon: AlalayGlyph.info,
                        text: StringsFil.pamilyaPairingSoon,
                        color: context.colors.warningCard,
                        textColor: context.colors.warningInk,
                      ),
                      const SizedBox(height: AlalayTheme.space20),
                      Text(StringsFil.pamilyaPhone, style: text.titleSmall),
                      const SizedBox(height: AlalayTheme.space4),
                      Text(
                        phone.isEmpty ? StringsFil.pamilyaNoContact : phone,
                        style: text.bodyLarge,
                      ),
                      if (phone.isEmpty)
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () =>
                                Navigator.of(context)
                                    .pushNamed(AppRoutes.settings),
                            child: const Text(
                              StringsFil.pamilyaAddInSettings,
                              style: TextStyle(
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AlalayTheme.space12),
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: context.colors.divider),
                            bottom: BorderSide(color: context.colors.divider),
                          ),
                        ),
                        child: SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            StringsFil.pamilyaUrgent,
                            style: text.titleSmall,
                          ),
                          subtitle: Text(
                            StringsFil.pamilyaUrgentHint,
                            style: text.bodySmall?.copyWith(
                              color: context.colors.inkMuted,
                            ),
                          ),
                          value: link.urgentAlertEnabled,
                          onChanged: c.setUrgentAlert,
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
