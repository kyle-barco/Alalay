import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/big_action_button.dart';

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

    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.featuresTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AlalayTheme.gutter),
          children: [
            BigActionButton(
              label: StringsFil.basahinTitle,
              hint: StringsFil.basahinHint,
              icon: Icons.photo_camera,
              height: 110,
              onPressed: () => open(AppRoutes.basahin),
            ),
            const SizedBox(height: 16),
            BigActionButton(
              label: StringsFil.paalalaTitle,
              hint: '${StringsFil.paalalaHint}. ${StringsFil.comingSprint2}.',
              icon: Icons.alarm,
              height: 110,
              color: AlalayTheme.confirm,
              onPressed: () => open(AppRoutes.paalala),
            ),
            const SizedBox(height: 16),
            BigActionButton(
              label: StringsFil.sanayinTitle,
              hint: '${StringsFil.sanayinHint}. ${StringsFil.comingSprint2}.',
              icon: Icons.psychology,
              height: 110,
              color: AlalayTheme.confirm,
              onPressed: () => open(AppRoutes.sanayin),
            ),
            const SizedBox(height: 16),
            BigActionButton(
              label: StringsFil.pamilyaTitle,
              hint: '${StringsFil.pamilyaHint}. ${StringsFil.comingSprint2}.',
              icon: Icons.family_restroom,
              height: 110,
              color: AlalayTheme.confirm,
              onPressed: () => open(AppRoutes.pamilya),
            ),
          ],
        ),
      ),
    );
  }
}
