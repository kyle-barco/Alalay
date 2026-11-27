import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/home_controller.dart';
import '../../../controllers/shell_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/home_action_card.dart';
import '../../widgets/home_header.dart';

/// Home: the two main actions ("Ano ito?" opens Basahin, "Magsalita" opens
/// the Lai tab) and today at a glance.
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
    final text = Theme.of(context).textTheme;
    final next = c.nextReminder;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.only(bottom: AlalayTheme.laiRaise),
        children: [
          HomeHeader(greeting: c.greeting),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AlalayTheme.gutterWide,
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
                          icon: Icons.photo_camera_outlined,
                          onPressed: () => _openBasahin(context),
                        ),
                      ),
                      const SizedBox(width: AlalayTheme.space16),
                      Expanded(
                        child: HomeActionCard(
                          label: StringsFil.magsalita,
                          hint: StringsFil.kausapinHint,
                          icon: Icons.mic_none,
                          onPressed: () => context
                              .read<ShellController>()
                              .select(AppTab.lai),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AlalayTheme.space20),
                _InfoCard(
                  icon: Icons.medication_outlined,
                  title: StringsFil.nextReminder,
                  headline: next == null ? StringsFil.noReminder : next.title,
                  sub: next == null
                      ? null
                      : '${ReplyTemplates.dayName(next.dueAt)}, '
                            '${ReplyTemplates.clockPhrase(next.dueAt)}',
                  trailing: next == null
                      ? null
                      : const Icon(
                          Icons.chevron_right,
                          color: AlalayTheme.inkSubtle,
                        ),
                ),
                if (c.todayMedicines.isNotEmpty)
                  _InfoCard(
                    icon: Icons.medication_outlined,
                    title: StringsFil.medicinesToday,
                    headline: [
                      for (final m in c.todayMedicines)
                        '${m.name}: ${m.times.map((t) => ReplyTemplates.clockPhrase(DateTime(2000, 1, 1, t.hour, t.minute))).join(', ')}',
                    ].join('\n'),
                  ),
                _InfoCard(
                  icon: c.practiceDoneToday
                      ? Icons.check_circle_outline
                      : Icons.track_changes,
                  title: StringsFil.todayPractice,
                  headline: c.practiceDoneToday
                      ? StringsFil.practiceDone
                      : StringsFil.practiceNotYet,
                  action: c.practiceDoneToday
                      ? null
                      : _SimulanPill(onPressed: () => _openSanayin(context)),
                ),
                const SizedBox(height: AlalayTheme.space8),
                Text(
                  ReplyTemplates.dayName(c.now),
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Cream list card: white icon disc, small title, bold headline, subtitle
/// and an optional trailing widget (chevron or button).
class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.headline,
    this.sub,
    this.trailing,
    this.action,
  });

  final IconData icon;
  final String title;
  final String headline;
  final String? sub;
  final Widget? trailing;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: AlalayTheme.space8),
      padding: const EdgeInsets.all(AlalayTheme.space16),
      decoration: BoxDecoration(
        color: AlalayTheme.card,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: AlalayTheme.iconDisc,
              height: AlalayTheme.iconDisc,
              decoration: const BoxDecoration(
                color: AlalayTheme.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 32, color: AlalayTheme.ink),
            ),
          ),
          const SizedBox(width: AlalayTheme.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: text.labelSmall?.copyWith(color: AlalayTheme.inkMuted),
                ),
                Text(headline, style: text.titleMedium),
                if (sub != null)
                  Text(
                    sub!,
                    style: text.bodySmall?.copyWith(
                      color: AlalayTheme.inkMuted,
                    ),
                  ),
                if (action != null) ...[
                  const SizedBox(height: AlalayTheme.space8),
                  action!,
                ],
              ],
            ),
          ),
          if (trailing != null) ...[
            const SizedBox(width: AlalayTheme.space8),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Yellow pill button on the practice card.
class _SimulanPill extends StatelessWidget {
  const _SimulanPill({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: StringsFil.simulan,
      excludeSemantics: true,
      child: Material(
        color: AlalayTheme.accent,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusAction),
        child: InkWell(
          borderRadius: BorderRadius.circular(AlalayTheme.radiusAction),
          onTap: onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AlalayTheme.minButtonHeight,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AlalayTheme.space20,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  StringsFil.simulan,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
