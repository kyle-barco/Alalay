import 'package:flutter/material.dart';

import '../../../config/theme.dart';
import '../../../utils/strings_fil.dart';

/// The Lai tab. Push-to-talk, saving with "Mali", recall, reminders by
/// voice and the urgent alert arrive in Sprint 2; the offline intent
/// parser and safety rules they use are already built and tested.
class LaiScreen extends StatelessWidget {
  const LaiScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text(StringsFil.laiTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AlalayTheme.gutter),
          children: [
            const SizedBox(height: 24),
            const Icon(Icons.mic, size: 96, color: AlalayTheme.confirm),
            const SizedBox(height: 20),
            Text(
              StringsFil.comingSoon,
              textAlign: TextAlign.center,
              style: text.headlineSmall,
            ),
          ],
        ),
      ),
    );
  }
}
