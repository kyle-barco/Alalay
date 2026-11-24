import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/reply_templates.dart';
import '../../utils/strings_fil.dart';

/// Large "Tawagan ang pamilya" and "911" buttons. Each opens the phone's
/// dialer with the number filled in; the senior presses call. If no family
/// number is saved, that button is disabled with a caption saying where to
/// add it.
class UrgentAlertSheet extends StatelessWidget {
  const UrgentAlertSheet({
    super.key,
    required this.hasFamilyPhone,
    required this.onCallFamily,
    required this.onCall911,
  });

  final bool hasFamilyPhone;
  final VoidCallback onCallFamily;
  final VoidCallback onCall911;

  static Future<void> show(
    BuildContext context, {
    required bool hasFamilyPhone,
    required VoidCallback onCallFamily,
    required VoidCallback onCall911,
  }) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => UrgentAlertSheet(
      hasFamilyPhone: hasFamilyPhone,
      onCallFamily: onCallFamily,
      onCall911: onCall911,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AlalayTheme.gutter),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.warning_amber,
                  color: AlalayTheme.danger,
                  size: 40,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(ReplyTemplates.urgent, style: text.titleLarge),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AlalayTheme.confirm,
                minimumSize: const Size.fromHeight(80),
              ),
              icon: const Icon(Icons.call, color: AlalayTheme.onPrimary),
              label: const Text(StringsFil.tawaganAngPamilya),
              onPressed: hasFamilyPhone ? onCallFamily : null,
            ),
            if (!hasFamilyPhone) ...[
              const SizedBox(height: 8),
              Text(StringsFil.noFamilyPhone, style: text.bodyMedium),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AlalayTheme.danger,
                minimumSize: const Size.fromHeight(80),
              ),
              icon: const Icon(Icons.emergency, color: AlalayTheme.onPrimary),
              label: const Text(StringsFil.tawag911),
              onPressed: onCall911,
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text(StringsFil.isara),
            ),
          ],
        ),
      ),
    );
  }
}
