import 'package:flutter/material.dart';

import '../../config/theme.dart';
import '../../utils/strings_fil.dart';

/// Temporary screen for modules that later phases will build.
class ComingSoonScreen extends StatelessWidget {
  const ComingSoonScreen({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AlalayTheme.gutter),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.construction, size: 72),
              const SizedBox(height: 20),
              Text(
                StringsFil.comingSoon,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 32),
              if (canPop)
                ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text(StringsFil.bumalik),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
