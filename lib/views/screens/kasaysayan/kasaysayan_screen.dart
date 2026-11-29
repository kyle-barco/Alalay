import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/paalala_controller.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/page_header.dart';
import '../../widgets/pill_segments.dart';
import '../../widgets/reminder_rows.dart';

/// Kasaysayan (LibHistory-Light.png): what happened to past reminders. Only
/// reminder answers are kept; no alert or scan log exists, and scanned
/// photos are never stored, so those two tabs say so.
class KasaysayanScreen extends StatefulWidget {
  const KasaysayanScreen({super.key});

  @override
  State<KasaysayanScreen> createState() => _KasaysayanScreenState();
}

class _KasaysayanScreenState extends State<KasaysayanScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<PaalalaController>().loadHistory();
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<PaalalaController>();
    final text = Theme.of(context).textTheme;
    final entries = c.historyEntries;
    return Scaffold(
      body: Column(
        children: [
          const PageHeader(
            title: StringsFil.kasaysayan,
            heading: StringsFil.kasaysayan,
            subtitle: StringsFil.kasaysayanSubtitle,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AlalayTheme.gutterWide,
                AlalayTheme.space8,
                AlalayTheme.gutterWide,
                AlalayTheme.gutter,
              ),
              children: [
                PillSegments(
                  labels: const [
                    StringsFil.tabPaalala,
                    StringsFil.tabBabala,
                    StringsFil.tabNaScan,
                  ],
                  selected: _tab,
                  onSelected: (i) => setState(() => _tab = i),
                ),
                const SizedBox(height: AlalayTheme.space12),
                if (_tab == 0) ...[
                  if (entries.isEmpty)
                    _Empty(text: StringsFil.emptyHistory)
                  else ...[
                    for (final (i, e) in entries.indexed)
                      ReminderRow(
                        entry: e,
                        subtitle:
                            '${StringsFil.shortDate(e.reminder.dueAt)} · '
                            '${StringsFil.clockLabel(e.reminder.dueAt)}',
                        divider: i < entries.length - 1,
                      ),
                    const SizedBox(height: AlalayTheme.space16),
                    Text(
                      StringsFil.missedNote,
                      style: text.bodySmall?.copyWith(
                        color: context.colors.inkMuted,
                      ),
                    ),
                  ],
                ] else if (_tab == 1)
                  _Empty(text: StringsFil.emptyAlerts)
                else
                  _Empty(text: StringsFil.emptyScans),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
  );
}
