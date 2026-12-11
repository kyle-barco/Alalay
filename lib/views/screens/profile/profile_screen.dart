import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/profile_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/list_card.dart';
import '../../widgets/list_row.dart';
import '../../widgets/page_header.dart';
import '../../widgets/readable_text.dart';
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
    final heading = name.isEmpty ? StringsFil.profileTitle : name;
    final familySub = StringsFil.pairedWith(c.family.memberName);
    final textSub = StringsFil.textPresetNames[c.textPreset];
    final voiceSub =
        '${StringsFil.rateNames[c.ratePreset]} · '
        '${StringsFil.toneSentence[c.pitchPreset]}';
    final themeSub = StringsFil.themeLabel(s.themeMode);
    final lockSub = StringsFil.lockLabel(s.lockMethod);
    List<String> readLines() => [
      heading,
      StringsFil.pamilyaTitle,
      familySub,
      StringsFil.settingsText,
      textSub,
      StringsFil.settingsVoiceName,
      voiceSub,
      StringsFil.settingsTheme,
      themeSub,
      StringsFil.settingsLock,
      lockSub,
      StringsFil.settingsTerms,
      StringsFil.settingsTermsHint,
      StringsFil.settingsAll,
    ];
    void openSettings() => Navigator.of(context).pushNamed(AppRoutes.settings);
    // Each row opens its own page; "Lahat ng setting" opens the full one.
    void open(String route) => Navigator.of(context).pushNamed(route);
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
            trailing: ScreenReaderButton(lines: readLines),
            rowLeading: HeaderIdentity(
              label: heading,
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
                  onTap: () => open(AppRoutes.settingsText),
                ),
                ListRow(
                  icon: AlalayGlyph.volume,
                  title: StringsFil.settingsVoiceName,
                  subtitle:
                      '${StringsFil.rateNames[c.ratePreset]} · '
                      '${StringsFil.toneSentence[c.pitchPreset]}',
                  trailing: chevron,
                  onTap: () => open(AppRoutes.settingsVoice),
                ),
                ListRow(
                  icon: AlalayGlyph.moon,
                  title: StringsFil.settingsTheme,
                  subtitle: StringsFil.themeLabel(s.themeMode),
                  trailing: chevron,
                  onTap: () => open(AppRoutes.settingsTheme),
                ),
                ListRow(
                  icon: AlalayGlyph.lock,
                  title: StringsFil.settingsLock,
                  subtitle: StringsFil.lockLabel(s.lockMethod),
                  trailing: chevron,
                  onTap: () => open(AppRoutes.settingsLock),
                ),
                ListRow(
                  icon: AlalayGlyph.shieldCheck,
                  title: StringsFil.settingsTerms,
                  subtitle: StringsFil.settingsTermsHint,
                  trailing: chevron,
                  divider: false,
                  onTap: () => open(AppRoutes.settingsPrivacy),
                ),
                const SizedBox(height: AlalayTheme.space16),
                Center(
                  child: TextButton(
                    onPressed: openSettings,
                    child: const ReadableText(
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
