import 'package:flutter/material.dart';

import '../../../config/theme.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/big_action_button.dart';

/// Home: two large actions, plus (in a later phase) the next reminder and
/// today's practice.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final navigator = Navigator.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(StringsFil.homeTitle),
        actions: [
          IconButton(
            tooltip: StringsFil.settingsTitle,
            icon: const Icon(Icons.settings),
            onPressed: () => navigator.pushNamed(AppRoutes.settings),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AlalayTheme.gutter),
          children: [
            BigActionButton(
              label: StringsFil.anoIto,
              hint: StringsFil.anoItoHint,
              icon: Icons.photo_camera,
              onPressed: () => navigator.pushNamed(AppRoutes.basahin),
            ),
            const SizedBox(height: 20),
            BigActionButton(
              label: StringsFil.magsalita,
              hint: StringsFil.magsalitaHint,
              icon: Icons.mic,
              color: AlalayTheme.confirm,
              onPressed: () => navigator.pushNamed(AppRoutes.usapan),
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              icon: const Icon(Icons.bookmarks),
              label: const Text(StringsFil.mgaAlaalaTitle),
              onPressed: () => navigator.pushNamed(AppRoutes.mgaAlaala),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              icon: const Icon(Icons.psychology),
              label: const Text(StringsFil.sanayinTitle),
              onPressed: () => navigator.pushNamed(AppRoutes.sanayin),
            ),
          ],
        ),
      ),
    );
  }
}
