import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/feature_row.dart';
import '../../widgets/page_header.dart';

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
    const gap = SizedBox(height: AlalayTheme.space12);
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(
            title: '',
            heading: StringsFil.featuresTitle,
            subtitle: StringsFil.featuresSubtitle,
            showBack: false,
            trailing: HeaderDisc(icon: Icons.volume_up_outlined),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AlalayTheme.gutterWide),
              children: [
                FeatureRow(
                  label: StringsFil.basahinTitle,
                  hint: StringsFil.basahinHint,
                  extra: StringsFil.basahinLine,
                  icon: Icons.photo_camera_outlined,
                  primary: true,
                  onPressed: () => open(AppRoutes.basahin),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.paalalaTitle,
                  hint: StringsFil.paalalaHint,
                  extra: StringsFil.remindersLeft(home.remindersLeftToday),
                  icon: Icons.notifications_none,
                  onPressed: () => open(AppRoutes.paalala),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.sanayinTitle,
                  hint: StringsFil.sanayinHint,
                  extra: StringsFil.upcomingLabel(practiceAt, home.now),
                  icon: Icons.track_changes,
                  onPressed: () => open(AppRoutes.sanayin),
                ),
                const SizedBox(height: AlalayTheme.space16),
                Text(
                  StringsFil.featuresFooter,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
