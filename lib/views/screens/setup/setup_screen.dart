import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_controller.dart';
import '../../../routes/app_routes.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_logo.dart';
import '../../widgets/caption_view.dart';
import '../../widgets/page_header.dart';
import 'setup_steps.dart';
import '../../widgets/motion/phase_switcher.dart';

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

  static String titleFor(SetupController c) => switch (c.step) {
    SetupStep.language => StringsFil.setupLanguageTitle,
    SetupStep.consent => StringsFil.setupHeadTerms,
    SetupStep.phone => StringsFil.setupHeadPhone,
    SetupStep.reading => StringsFil.setupHeadReading,
    SetupStep.listening => StringsFil.setupHeadListening,
    SetupStep.voiceCheck => StringsFil.setupHeadReady,
    SetupStep.medicines => StringsFil.setupHeadMedicines,
    SetupStep.practice => StringsFil.setupHeadPractice,
    SetupStep.family => StringsFil.setupHeadFamily,
    SetupStep.permissions => StringsFil.setupHeadReady,
    SetupStep.done => StringsFil.setupReadyFor(c.yourName),
  };

  static String? subtitleFor(SetupStep step) => switch (step) {
    SetupStep.practice => StringsFil.setupSubPractice,
    SetupStep.family => StringsFil.setupSubFamily,
    SetupStep.voiceCheck || SetupStep.permissions => StringsFil.setupSubReady,
    SetupStep.language => StringsFil.setupTagline,
    _ => null,
  };

  /// The yellow button at the bottom says what happens next.
  static String forwardLabelFor(SetupStep step) => switch (step) {
    SetupStep.listening => StringsFil.ctaClear,
    SetupStep.consent => StringsFil.ctaAgree,
    SetupStep.done => StringsFil.ctaHome,
    _ => StringsFil.ctaNext,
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
    final stepLabel = c.isNumbered
        ? StringsFil.stepLabel(c.stepNumber, c.stepCount)
        : '';
    return PopScope(
      canPop: c.isFirstStep,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(c.back);
      },
      child: Scaffold(
        body: Column(
          children: [
            PageHeader(
              title: stepLabel,
              heading: titleFor(c),
              subtitle: subtitleFor(c.step),
              leading: c.isFirstStep
                  ? null
                  : HeaderDisc(
                      icon: Icons.chevron_left,
                      label: StringsFil.bumalik,
                      onTap: () => _go(c.back),
                    ),
              bottom: c.isNumbered
                  ? _StepSegments(
                      current: c.stepNumber,
                      total: c.stepCount,
                      label: stepLabel,
                    )
                  : (c.isFirstStep || isDone)
                  ? const Padding(
                      padding: EdgeInsets.only(top: AlalayTheme.space8),
                      child: AlalayLogo(word: 'alala', size: 56),
                    )
                  : null,
            ),
            Expanded(
              // Not lazy: every option of a step is built, even off screen.
              child: SingleChildScrollView(
                controller: _scroll,
                padding: const EdgeInsets.all(AlalayTheme.gutter),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    CaptionView(
                      text: c.caption,
                      speaking: c.isSpeaking,
                      onRepeat: c.repeatCaption,
                      onSlower: c.repeatSlower,
                    ),
                    const SizedBox(height: AlalayTheme.space20),
                    PhaseSwitcher(
                      child: SetupStepBody(key: ValueKey(c.step), step: c.step),
                    ),
                  ],
                ),
              ),
            ),
            _BottomBar(
              forwardLabel: forwardLabelFor(c.step),
              forwardEnabled: isDone ? c.canFinish : !c.finishing,
              onForward: isDone ? () => _finish(c) : () => _go(c.next),
            ),
          ],
        ),
      ),
    );
  }
}

/// One white dash per step, dimmed until reached (SetupMeds in the refs).
class _StepSegments extends StatelessWidget {
  const _StepSegments({
    required this.current,
    required this.total,
    required this.label,
  });

  final int current;
  final int total;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.only(top: AlalayTheme.space8),
        child: Row(
          children: [
            for (var i = 1; i <= total; i++) ...[
              if (i > 1) const SizedBox(width: AlalayTheme.space4),
              Expanded(
                child: Container(
                  height: AlalayTheme.space4,
                  decoration: BoxDecoration(
                    color: AlalayTheme.onPrimary.withValues(
                      alpha: i <= current ? 1 : 0.3,
                    ),
                    borderRadius: BorderRadius.circular(AlalayTheme.space4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// One yellow call to action pinned under a hairline (all Setup refs).
class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.forwardLabel,
    required this.forwardEnabled,
    required this.onForward,
  });

  final String forwardLabel;
  final bool forwardEnabled;
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AlalayTheme.background,
        border: Border(top: BorderSide(color: AlalayTheme.card)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AlalayTheme.gutter,
            AlalayTheme.space12,
            AlalayTheme.gutter,
            AlalayTheme.space12,
          ),
          child: ElevatedButton(
            onPressed: forwardEnabled ? onForward : null,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(forwardLabel, maxLines: 1),
            ),
          ),
        ),
      ),
    );
  }
}
