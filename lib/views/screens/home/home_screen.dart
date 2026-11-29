import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/home_action_card.dart';
import '../../widgets/home_header.dart';
import '../../widgets/list_card.dart';
import '../../widgets/alalay_icons.dart';

/// Home: the two main actions ("Ano ito?" opens Basahin, "Magsalita" opens
/// the Lai tab) and the next reminder and practice at a glance.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openBasahin(BuildContext context) async {
    final home = context.read<HomeController>();
    await Navigator.of(context).pushNamed(AppRoutes.basahin);
    await home.load();
  }

  Future<void> _openSanayin(BuildContext context) async {
    final home = context.read<HomeController>();
    await Navigator.of(context).pushNamed(AppRoutes.sanayin);
    await home.load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HomeController>();
    final seniorName = context.select<SettingsController, String?>(
      (s) => s.settings.seniorName,
    );
    final next = c.nextReminder;
    final due = c.practiceDueCount;
    final canPractice = !c.practiceDoneToday && due > 0;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: AlalayTheme.laiRaise),
        children: [
          HomeHeader(greeting: c.greetingFor(seniorName)),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.gutterWide,
              AlalayTheme.space12,
              AlalayTheme.gutterWide,
              0,
            ),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: HomeActionCard(
                          label: StringsFil.anoIto,
                          hint: StringsFil.anoItoHint,
                          icon: AlalayGlyph.camera,
                          onPressed: () => _openBasahin(context),
                        ),
                      ),
                      const SizedBox(width: AlalayTheme.cardGap),
                      Expanded(
                        child: HomeActionCard(
                          label: StringsFil.magsalita,
                          hint: StringsFil.kausapinHint,
                          icon: AlalayGlyph.mic,
                          soft: true,
                          onPressed: () => context
                              .read<ShellController>()
                              .select(AppTab.lai),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AlalayTheme.space12),
                ListCard(
                  icon: AlalayGlyph.medicine,
                  title: StringsFil.nextReminder,
                  headline: next == null ? StringsFil.noReminder : next.title,
                  sub: next == null
                      ? null
                      : StringsFil.upcomingLabel(next.dueAt, c.now),
                  trailing: next == null
                      ? null
                      : AlalayIcon(
                          AlalayGlyph.chevronRight,
                          color: context.colors.inkSubtle,
                        ),
                ),
                ListCard(
                  icon: c.practiceDoneToday
                      ? AlalayGlyph.check
                      : AlalayGlyph.target,
                  title: StringsFil.todayPractice,
                  headline: c.practiceDoneToday
                      ? StringsFil.practiceDone
                      : due == 0
                      ? StringsFil.practiceNotYet
                      : StringsFil.practiceQuestions(due),
                  sub: canPractice
                      ? StringsFil.practiceMinutes(c.practiceMinutes)
                      : null,
                  trailing: canPractice
                      ? SmallPill(
                          label: StringsFil.simulan,
                          onPressed: () => _openSanayin(context),
                        )
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
