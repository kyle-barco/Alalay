import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../controllers/sanayin_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../controllers/setup_task_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../models/app_settings.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/home_action_card.dart';
import '../../widgets/home_header.dart';
import '../../widgets/list_card.dart';
import '../../widgets/setup_task_card.dart';

/// Home: the two main actions ("Ano ito?" opens Basahin, "Magsalita" opens
/// the Lai tab), the one-at-a-time "Ihanda ang AlalAi" setup card, and the
/// next reminder and practice at a glance.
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

  /// Opens a setup card's task. A saved task may add medicines or change
  /// the practice time, so the alarms and the glance cards catch up.
  Future<void> _openTask(BuildContext context, SetupTask task) async {
    final home = context.read<HomeController>();
    final paalala = context.read<PaalalaController>();
    final sanayin = context.read<SanayinController>();
    final saved = await Navigator.of(context)
        .pushNamed(AppRoutes.setupTask, arguments: task);
    if (saved == true) {
      await paalala.sync();
      await sanayin.sync();
    }
    await home.load();
  }

  static (AlalayGlyph, String, String) _taskText(SetupTask task) =>
      switch (task) {
        SetupTask.medicines => (
          AlalayGlyph.medicine,
          StringsFil.taskMedicinesHeadline,
          StringsFil.taskMedicinesSub,
        ),
        SetupTask.family => (
          AlalayGlyph.users,
          StringsFil.taskFamilyHeadline,
          StringsFil.taskFamilySub,
        ),
        SetupTask.practice => (
          AlalayGlyph.clock,
          StringsFil.taskPracticeHeadline,
          StringsFil.taskPracticeSub,
        ),
        SetupTask.phoneLock => (
          AlalayGlyph.lock,
          StringsFil.taskPhoneLockHeadline,
          StringsFil.taskPhoneLockSub,
        ),
      };

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HomeController>();
    final tasks = context.watch<SetupTaskController>();
    final task = tasks.nextTask;
    final seniorName = context.select<SettingsController, String?>(
      (s) => s.settings.seniorName,
    );
    final next = c.nextReminder;
    final due = c.practiceDueCount;
    final canPractice = !c.practiceDoneToday && due > 0;
    final greeting = c.greetingFor(seniorName);
    List<String> readLines() {
      final lines = <String>[
        greeting,
        StringsFil.homeHeadline,
        StringsFil.anoIto,
        StringsFil.anoItoHint,
        StringsFil.magsalita,
        StringsFil.kausapinHint,
      ];
      if (task != null) {
        final (_, headline, sub) = _taskText(task);
        lines.addAll([
          StringsFil.setupTasksLabel(tasks.doneCount + 1, tasks.total),
          headline,
          sub,
          StringsFil.simulan,
          StringsFil.mamayaNa,
        ]);
      }
      lines.addAll([
        StringsFil.nextReminder,
        next == null ? StringsFil.noReminder : next.title,
        if (next != null) StringsFil.upcomingLabel(next.dueAt, c.now),
        StringsFil.todayPractice,
        c.practiceDoneToday
            ? StringsFil.practiceDone
            : due == 0
            ? StringsFil.practiceNotYet
            : StringsFil.practiceQuestions(due),
        if (canPractice) StringsFil.practiceMinutes(c.practiceMinutes),
        if (canPractice) StringsFil.simulan,
      ]);
      return lines;
    }

    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: AlalayTheme.laiRaise),
        children: [
          HomeHeader(greeting: greeting, readLines: readLines),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.gutterWide,
              AlalayTheme.space12,
              AlalayTheme.gutterWide,
              0,
            ),
            child: Column(
              children: [
                LayoutBuilder(
                  builder: (context, box) {
                    // Side by side while the words fit half the width;
                    // two full-width rows at large text sizes.
                    final half = (box.maxWidth - AlalayTheme.cardGap) / 2;
                    final wide = !HomeActionCard.fitsHalf(
                      context: context,
                      width: half,
                      labels: const [StringsFil.anoIto, StringsFil.magsalita],
                      hints: const [
                        StringsFil.anoItoHint,
                        StringsFil.kausapinHint,
                      ],
                    );
                    final read = HomeActionCard(
                      label: StringsFil.anoIto,
                      hint: StringsFil.anoItoHint,
                      icon: AlalayGlyph.camera,
                      wide: wide,
                      onPressed: () => _openBasahin(context),
                    );
                    final talk = HomeActionCard(
                      label: StringsFil.magsalita,
                      hint: StringsFil.kausapinHint,
                      // Lai's chat-bubble face; the mic is on the navbar's
                      // Lai button.
                      icon: AlalayGlyph.lai,
                      soft: true,
                      wide: wide,
                      onPressed: () =>
                          context.read<ShellController>().select(AppTab.lai),
                    );
                    if (wide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          read,
                          const SizedBox(height: AlalayTheme.cardGap),
                          talk,
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: read),
                          const SizedBox(width: AlalayTheme.cardGap),
                          Expanded(child: talk),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: AlalayTheme.space12),
                if (task != null)
                  Builder(
                    builder: (context) {
                      final (icon, headline, sub) = _taskText(task);
                      return SetupTaskCard(
                        label: StringsFil.setupTasksLabel(
                          tasks.doneCount + 1,
                          tasks.total,
                        ),
                        icon: icon,
                        headline: headline,
                        sub: sub,
                        startLabel: StringsFil.simulan,
                        laterLabel: StringsFil.mamayaNa,
                        onStart: () => _openTask(context, task),
                        onLater: tasks.later,
                      );
                    },
                  ),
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
