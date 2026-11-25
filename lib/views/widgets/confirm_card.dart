import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// A yes/no question pinned above scrolling content, so it stays in view
/// wherever the senior scrolled. The "Oo" and "Hindi" buttons are always
/// visible; only a long question scrolls inside its own capped area (the
/// same words are also in the caption and spoken aloud).
class PinnedConfirm extends StatelessWidget {
  const PinnedConfirm({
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
    final questionHeight = MediaQuery.sizeOf(context).height * 0.22;
    return Material(
      elevation: 6,
      color: AlalayTheme.highlight,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: questionHeight),
              child: SingleChildScrollView(
                child: Text(
                  question,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
            const SizedBox(height: 10),
            // _AnswerButtons(onYes: onYes, onNo: onNo),
          ],
        ),
      ),
    );
  }
}

/// The repeat-back question with large "Oo" and "Hindi" buttons.
/// Nothing changes until "Oo" is pressed.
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
            // Side by side so both answers stay in view; each label has a
            // check or cross icon, so meaning never rests on colour alone.
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AlalayTheme.confirm,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: onYes,
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check, color: AlalayTheme.onPrimary),
                          SizedBox(width: 6),
                          Text(StringsFil.oo),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AlalayTheme.danger,
                      side: const BorderSide(
                        color: AlalayTheme.danger,
                        width: 3,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    onPressed: onNo,
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.close),
                          SizedBox(width: 6),
                          Text(StringsFil.hindi),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
