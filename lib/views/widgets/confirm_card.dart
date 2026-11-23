import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// The repeat-back question with large "Oo" and "Hindi" buttons (CC-03).
/// Nothing is saved until "Oo" is pressed.
class ConfirmCard extends StatelessWidget {
  const ConfirmCard({
    super.key,
    required this.question,
    required this.onYes,
    required this.onNo,
  });

  final String question;
  final VoidCallback onYes;
  final VoidCallback onNo;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AlalayTheme.highlight,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(question, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AlalayTheme.confirm,
              ),
              icon: const Icon(Icons.check, color: AlalayTheme.onPrimary),
              label: const Text(StringsFil.oo),
              onPressed: onYes,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AlalayTheme.danger,
                side: const BorderSide(color: AlalayTheme.danger, width: 3),
              ),
              icon: const Icon(Icons.close),
              label: const Text(StringsFil.hindi),
              onPressed: onNo,
            ),
          ],
        ),
      ),
    );
  }
}
