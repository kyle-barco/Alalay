import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/feature_row.dart';
import '../../widgets/page_header.dart';

/// "Mga Gamit": Basahin, Paalala, Sanayin and Pamilya, each one tap away.
class FeaturesScreen extends StatelessWidget {
  const FeaturesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Future<void> open(String route) async {
      final home = context.read<HomeController>();
      await Navigator.of(context).pushNamed(route);
      await home.load();
    }

    const gap = SizedBox(height: AlalayTheme.space12);
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(
            title: '',
            heading: StringsFil.featuresTitle,
            subtitle: StringsFil.featuresSubtitle,
            showBack: false,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AlalayTheme.gutter),
              children: [
                FeatureRow(
                  label: StringsFil.basahinTitle,
                  hint: StringsFil.basahinHint,
                  icon: Icons.photo_camera_outlined,
                  primary: true,
                  onPressed: () => open(AppRoutes.basahin),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.paalalaTitle,
                  hint: StringsFil.paalalaHint,
                  icon: Icons.notifications_none,
                  onPressed: () => open(AppRoutes.paalala),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.sanayinTitle,
                  hint: StringsFil.sanayinHint,
                  icon: Icons.track_changes,
                  onPressed: () => open(AppRoutes.sanayin),
                ),
                gap,
                FeatureRow(
                  label: StringsFil.pamilyaTitle,
                  hint:
                      '${StringsFil.pamilyaHint}. ${StringsFil.comingSprint2}.',
                  icon: Icons.family_restroom,
                  onPressed: () => open(AppRoutes.pamilya),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
