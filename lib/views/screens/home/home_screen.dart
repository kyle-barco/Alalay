import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/big_action_button.dart';

/// Home: the two main actions ("Ano ito?" opens Basahin, "Kausapin si Lai"
/// opens the Lai tab) and today at a glance.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _openBasahin(BuildContext context) async {
    final home = context.read<HomeController>();
    await Navigator.of(context).pushNamed(AppRoutes.basahin);
    await home.load();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<HomeController>();
    final text = Theme.of(context).textTheme;
    final next = c.nextReminder;
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.homeTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AlalayTheme.gutter),
          children: [
            BigActionButton(
              label: StringsFil.anoIto,
              hint: StringsFil.anoItoHint,
              icon: Icons.photo_camera,
              onPressed: () => _openBasahin(context),
            ),
            const SizedBox(height: 20),
            BigActionButton(
              label: StringsFil.kausapinSiLai,
              hint: StringsFil.kausapinHint,
              icon: Icons.mic,
              color: AlalayTheme.confirm,
              onPressed: () =>
                  context.read<ShellController>().select(AppTab.lai),
            ),
            const SizedBox(height: 28),
            _GlanceCard(
              icon: Icons.alarm,
              title: StringsFil.nextReminder,
              body: next == null
                  ? StringsFil.noReminder
                  : '${next.title}\n${ReplyTemplates.dayName(next.dueAt)}, '
                        '${ReplyTemplates.clockPhrase(next.dueAt)}',
            ),
            if (c.todayMedicines.isNotEmpty)
              _GlanceCard(
                icon: Icons.medication,
                title: StringsFil.medicinesToday,
                body: [
                  for (final m in c.todayMedicines)
                    '${m.name}: ${m.times.map((t) => ReplyTemplates.clockPhrase(DateTime(2000, 1, 1, t.hour, t.minute))).join(', ')}',
                ].join('\n'),
              ),
            _GlanceCard(
              icon: c.practiceDoneToday ? Icons.check_circle : Icons.psychology,
              title: StringsFil.todayPractice,
              body: c.practiceDoneToday
                  ? StringsFil.practiceDone
                  : StringsFil.practiceNotYet,
            ),
            const SizedBox(height: 8),
            Text(
              ReplyTemplates.dayName(c.now),
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

class _GlanceCard extends StatelessWidget {
  const _GlanceCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AlalayTheme.primary, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  const SizedBox(height: 4),
                  Text(body, style: text.bodyLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
