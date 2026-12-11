import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/feature_row.dart';
import '../../widgets/page_header.dart';
import '../../widgets/readable_text.dart';
import '../../widgets/alalay_icons.dart';

/// "Mga Gamit": Basahin, Paalala and Sanayin, each one tap away.
class FeaturesScreen extends StatelessWidget {
  const FeaturesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Future<void> open(String route) async {
      final home = context.read<HomeController>();
      await Navigator.of(context).pushNamed(route);
      await home.load();
    }

    final home = context.watch<HomeController>();
    final s = context.watch<SettingsController>().settings;
    final practiceAt = home.nextPracticeAt(s.practiceHour, s.practiceMinute);
    final remindersLeft = StringsFil.remindersLeft(home.remindersLeftToday);
    final nextPractice = StringsFil.upcomingLabel(practiceAt, home.now);
    List<String> readLines() => [
      StringsFil.featuresTitle,
      StringsFil.featuresSubtitle,
      StringsFil.basahinTitle,
      StringsFil.basahinHint,
      StringsFil.basahinLine,
      StringsFil.paalalaTitle,
      StringsFil.paalalaHint,
      remindersLeft,
      StringsFil.sanayinTitle,
      StringsFil.sanayinHint,
      nextPractice,
      StringsFil.pakingganTitle,
      StringsFil.pakingganSubtitle,
      StringsFil.featuresFooter,
    ];
    const gap = SizedBox(height: AlalayTheme.space12);
    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: '',
            rowLeading: const HeaderIdentity(
              label: StringsFil.featuresTitle,
              glyph: AlalayGlyph.grid,
            ),
            subtitle: StringsFil.featuresSubtitle,
            showBack: false,
            trailing: ScreenReaderButton(lines: readLines),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AlalayTheme.gutterWide),
              children: [
                FeatureRow(
                  label: StringsFil.basahinTitle,
                  hint: StringsFil.basahinHint,
                  extra: StringsFil.basahinLine,
                  icon: AlalayGlyph.camera,
                  primary: true,
                  onPressed: () => open(AppRoutes.basahin),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.paalalaTitle,
                  hint: StringsFil.paalalaHint,
                  extra: StringsFil.remindersLeft(home.remindersLeftToday),
                  icon: AlalayGlyph.bell,
                  onPressed: () => open(AppRoutes.paalala),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.sanayinTitle,
                  hint: StringsFil.sanayinHint,
                  extra: StringsFil.upcomingLabel(practiceAt, home.now),
                  icon: AlalayGlyph.target,
                  onPressed: () => open(AppRoutes.sanayin),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.pakingganTitle,
                  hint: StringsFil.pakingganSubtitle,
                  icon: AlalayGlyph.mic,
                  onPressed: () => open(AppRoutes.pakinggan),
                ),
                const SizedBox(height: AlalayTheme.space16),
                ReadableText(
                  StringsFil.featuresFooter,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: AlalayTheme.listSub,
                    color: context.colors.inkSubtle,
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
