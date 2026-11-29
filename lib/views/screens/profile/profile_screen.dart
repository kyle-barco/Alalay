import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/profile_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/list_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/page_header.dart';

/// Profile (Profile-Light.png): who this is, the family link and a short
/// list of settings. The controls themselves live on the Settings screen.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final s = c.settings;
    final text = Theme.of(context).textTheme;
    final name = (s.seniorName ?? '').trim();
    void openSettings() => Navigator.of(context).pushNamed(AppRoutes.settings);
    const chevron = Icon(Icons.chevron_right, color: AlalayTheme.inkSubtle);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: '',
            showBack: false,
            trailing: const HeaderDisc(icon: Icons.volume_up_outlined),
            footer: Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    width: AlalayTheme.avatarLg,
                    height: AlalayTheme.avatarLg,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: AlalayTheme.accent,
                      shape: BoxShape.circle,
                    ),
                    child: name.isEmpty
                        ? const Icon(Icons.person_outline, size: 30)
                        : Text(
                            StringsFil.initials(name),
                            style: text.titleLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: AlalayTheme.space16),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      name.isEmpty ? StringsFil.profileTitle : name,
                      style: text.headlineSmall?.copyWith(
                        color: AlalayTheme.onPrimary,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutterWide,
                AlalayTheme.space8,
                AlalayTheme.gutterWide,
                AlalayTheme.gutter + AlalayTheme.laiRaise,
              ),
              children: [
                CaptionView(
                  text: c.caption,
                  speaking: c.isSpeaking,
                  onRepeat: c.repeatCaption,
                  onSlower: c.repeatSlower,
                ),
                ListCard(
                  icon: Icons.people_outline,
                  headline: StringsFil.pamilyaTitle,
                  sub: StringsFil.pairedWith(c.family.memberName),
                  trailing: chevron,
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.pamilya),
                ),
                ListRow(
                  icon: Icons.text_fields,
                  title: StringsFil.settingsText,
                  subtitle: StringsFil.textPresetNames[c.textPreset],
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: Icons.volume_up_outlined,
                  title: StringsFil.settingsVoiceName,
                  subtitle:
                      '${StringsFil.rateNames[c.ratePreset]} · '
                      '${StringsFil.toneSentence[c.pitchPreset]}',
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: Icons.lock_outline,
                  title: StringsFil.settingsLock,
                  subtitle: StringsFil.lockLabel(s.lockMethod),
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: Icons.shield_outlined,
                  title: StringsFil.settingsTerms,
                  subtitle: StringsFil.settingsTermsHint,
                  trailing: chevron,
                  divider: false,
                  onTap: openSettings,
                ),
                const SizedBox(height: AlalayTheme.space16),
                Center(
                  child: TextButton(
                    onPressed: openSettings,
                    child: const Text(
                      StringsFil.settingsAll,
                      style: TextStyle(decoration: TextDecoration.underline),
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
