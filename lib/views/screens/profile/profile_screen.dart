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
import '../../widgets/alalay_icons.dart';

/// Profile (Profile-Light.png): who this is, the family link and a short
/// list of settings. The controls themselves live on the Settings screen.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final s = c.settings;
    final name = (s.seniorName ?? '').trim();
    void openSettings() => Navigator.of(context).pushNamed(AppRoutes.settings);
    final chevron = AlalayIcon(
      AlalayGlyph.chevronRight,
      size: AlalayTheme.chevronSm,
      strokeWidth: 2,
      color: context.colors.inkSubtle,
    );
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: '',
            showBack: false,
            trailing: const HeaderDisc(icon: AlalayGlyph.volume),
            rowLeading: HeaderIdentity(
              label: name.isEmpty ? StringsFil.profileTitle : name,
              glyph: AlalayGlyph.user,
              initials: name.isEmpty ? null : StringsFil.initials(name),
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
                  icon: AlalayGlyph.users,
                  headline: StringsFil.pamilyaTitle,
                  sub: StringsFil.pairedWith(c.family.memberName),
                  trailing: chevron,
                  onTap: () =>
                      Navigator.of(context).pushNamed(AppRoutes.pamilya),
                ),
                ListRow(
                  icon: AlalayGlyph.textSize,
                  title: StringsFil.settingsText,
                  subtitle: StringsFil.textPresetNames[c.textPreset],
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: AlalayGlyph.volume,
                  title: StringsFil.settingsVoiceName,
                  subtitle:
                      '${StringsFil.rateNames[c.ratePreset]} · '
                      '${StringsFil.toneSentence[c.pitchPreset]}',
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: AlalayGlyph.moon,
                  title: StringsFil.settingsTheme,
                  subtitle: StringsFil.themeLabel(s.themeMode),
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: AlalayGlyph.lock,
                  title: StringsFil.settingsLock,
                  subtitle: StringsFil.lockLabel(s.lockMethod),
                  trailing: chevron,
                  onTap: openSettings,
                ),
                ListRow(
                  icon: AlalayGlyph.shieldCheck,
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
