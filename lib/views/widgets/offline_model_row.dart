import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/app_config.dart';
import '../../config/theme.dart';
import '../../controllers/settings_controller.dart';
import '../../utils/strings_fil.dart';
import 'confirm_card.dart';

/// "Offline na Lai": download, progress, ready and remove for the on-device
/// model. Hidden when this build has no model to download.
class OfflineModelRow extends StatefulWidget {
  const OfflineModelRow({super.key});

  @override
  State<OfflineModelRow> createState() => _OfflineModelRowState();
}

class _OfflineModelRowState extends State<OfflineModelRow> {
  bool _asking = false;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SettingsController>();
    if (!c.modelAvailable) return const SizedBox.shrink();
    final text = Theme.of(context).textTheme;
    final mb = (AppConfig.localModelBytes / 1000000).round();
    final Widget action;
    if (c.modelDownloading) {
      action = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: StringsFil.offlineModelTitle,
            value: '${(c.modelProgress * 100).round()}%',
            child: LinearProgressIndicator(value: c.modelProgress),
          ),
          const SizedBox(height: AlalayTheme.space8),
          OutlinedButton(
            onPressed: c.cancelModelDownload,
            child: const Text(StringsFil.offlineModelCancel),
          ),
        ],
      );
    } else if (c.modelInstalled) {
      action = _asking
          ? ConfirmCard(
              question: StringsFil.offlineModelRemoveQuestion,
              onYes: () {
                setState(() => _asking = false);
                c.removeModel();
              },
              onNo: () => setState(() => _asking = false),
            )
          : OutlinedButton(
              style: AlalayTheme.dangerOutlined(context),
              onPressed: () => setState(() => _asking = true),
              child: const Text(StringsFil.offlineModelRemove),
            );
    } else {
      action = ElevatedButton(
        onPressed: c.downloadModel,
        child: const Text(StringsFil.offlineModelDownload),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AlalayTheme.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(StringsFil.offlineModelTitle, style: text.titleSmall),
          Text(
            c.modelInstalled
                ? StringsFil.offlineModelReady
                : '${StringsFil.offlineModelHint}'
                      '${mb > 0 ? ' ${StringsFil.offlineModelSize(mb)}.' : ''}',
            style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
          ),
          if (c.modelFailed)
            Text(
              StringsFil.offlineModelFailed,
              style: text.bodySmall?.copyWith(color: context.colors.danger),
            ),
          const SizedBox(height: AlalayTheme.space8),
          action,
        ],
      ),
    );
  }
}
