import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/caption_view.dart';
import 'setup_steps.dart';

/// Setup: one step per screen, a spoken prompt and caption on each, and
/// large Bumalik / Ituloy buttons.
class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> with WidgetsBindingObserver {
  final ScrollController _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SetupController>().start();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _scroll.dispose();
    super.dispose();
  }

  /// Exact alarms, full-screen alerts and battery exemption are granted on
  /// system screens; re-check when the senior comes back to the app.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final c = context.read<SetupController>();
      if (c.step == SetupStep.permissions) c.refreshPermissions();
    }
  }

  static String titleFor(SetupStep step) => switch (step) {
    SetupStep.language => StringsFil.setupLanguageTitle,
    SetupStep.consent => StringsFil.setupConsentTitle,
    SetupStep.phone => StringsFil.setupPhoneTitle,
    SetupStep.reading => StringsFil.setupReadingTitle,
    SetupStep.listening => StringsFil.setupListeningTitle,
    SetupStep.voiceCheck => StringsFil.setupVoiceTitle,
    SetupStep.medicines => StringsFil.setupMedicinesTitle,
    SetupStep.practice => StringsFil.setupPracticeTitle,
    SetupStep.family => StringsFil.setupFamilyTitle,
    SetupStep.permissions => StringsFil.setupPermissionsTitle,
    SetupStep.done => StringsFil.setupDoneTitle,
  };

  Future<void> _go(Future<void> Function() move) async {
    final future = move();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    await future;
  }

  Future<void> _finish(SetupController c) async {
    final navigator = Navigator.of(context);
    if (await c.finish()) {
      navigator.pushNamedAndRemoveUntil(AppRoutes.home, (_) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final isDone = c.step == SetupStep.done;
    return PopScope(
      canPop: c.isFirstStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(c.back);
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: false,
          title: Text(titleFor(c.step)),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(8),
            child: LinearProgressIndicator(
              value: c.stepNumber / c.stepCount,
              minHeight: 8,
              semanticsLabel:
                  '${StringsFil.stepOf} ${c.stepNumber} '
                  'ng ${c.stepCount}',
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.all(AlalayTheme.gutter),
                  children: [
                    Text(
                      '${StringsFil.stepOf} ${c.stepNumber} ng ${c.stepCount}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 8),
                    CaptionView(
                      text: c.caption,
                      speaking: c.isSpeaking,
                      onRepeat: c.repeatCaption,
                      onSlower: c.repeatSlower,
                    ),
                    const SizedBox(height: 20),
                    SetupStepBody(step: c.step),
                  ],
                ),
              ),
              _BottomBar(
                showBack: !c.isFirstStep,
                forwardLabel: isDone ? StringsFil.simulan : StringsFil.ituloy,
                forwardEnabled: isDone ? c.canFinish : !c.finishing,
                onBack: () => _go(c.back),
                onForward: isDone ? () => _finish(c) : () => _go(c.next),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.showBack,
    required this.forwardLabel,
    required this.forwardEnabled,
    required this.onBack,
    required this.onForward,
  });

  final bool showBack;
  final String forwardLabel;
  final bool forwardEnabled;
  final VoidCallback onBack;
  final VoidCallback onForward;

  Widget _label(String text) =>
      FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1));

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      color: AlalayTheme.background,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AlalayTheme.gutter,
          12,
          AlalayTheme.gutter,
          12,
        ),
        child: Row(
          children: [
            if (showBack) ...[
              Expanded(
                child: OutlinedButton(
                  onPressed: onBack,
                  child: _label(StringsFil.bumalik),
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: forwardEnabled ? onForward : null,
                child: _label(forwardLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
