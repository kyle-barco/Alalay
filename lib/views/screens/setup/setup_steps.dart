import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/setup_controller.dart';
import '../../../models/app_permission.dart';
import '../../../models/app_settings.dart';
import '../../../utils/reply_templates.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/alalay_icons.dart';
import '../../widgets/chat_bubbles.dart';
import '../../widgets/list_row.dart';
import '../../widgets/offline_model_row.dart';
import '../../widgets/option_tile.dart';
import '../../widgets/pill_chip.dart';
import '../../widgets/pill_segments.dart';
import 'setup_parts.dart';

/// The body of the current Setup step.
class SetupStepBody extends StatelessWidget {
  const SetupStepBody({super.key, required this.step});

  final SetupStep step;

  @override
  Widget build(BuildContext context) => switch (step) {
    SetupStep.language => const _LanguageStep(),
    SetupStep.consent => const _ConsentStep(),
    SetupStep.reading => const _ReadingStep(),
    SetupStep.listening => const _ListeningStep(),
    SetupStep.downloads => const _DownloadsStep(),
    SetupStep.permissions => const _PermissionsStep(),
    SetupStep.done => const _DoneStep(),
  };
}

// ---------------------------------------------------------------- SU-01
class _LanguageStep extends StatelessWidget {
  const _LanguageStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final current = c.settings.language;
    const langs = [
      (AppLanguage.filipino, StringsFil.langFilipino),
      (AppLanguage.english, StringsFil.langEnglish),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PillSegments(
          labels: [for (final l in langs) l.$2],
          selected: langs.indexWhere((l) => l.$1 == current),
          onSelected: (i) => c.chooseLanguage(langs[i].$1),
        ),
        if (current == AppLanguage.english) ...[
          const SizedBox(height: AlalayTheme.space12),
          Text(
            StringsFil.englishNote,
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-06
class _ConsentStep extends StatefulWidget {
  const _ConsentStep();

  @override
  State<_ConsentStep> createState() => _ConsentStepState();
}

class _ConsentStepState extends State<_ConsentStep> {
  /// null until the senior answers the little quiz. It teaches; it does not
  /// block (only the checkbox does, SU-06).
  bool? _quizRight;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    Widget bullet(String s) => Padding(
      padding: const EdgeInsets.only(bottom: AlalayTheme.space12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AlalayIcon(AlalayGlyph.check, size: 18),
          const SizedBox(width: AlalayTheme.space12),
          Expanded(child: Text(s, style: text.bodyMedium)),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bullet(StringsFil.termsLocal),
        bullet(StringsFil.termsMasked),
        bullet(StringsFil.termsNotDoctor),
        Container(
          padding: const EdgeInsets.all(AlalayTheme.space16),
          decoration: BoxDecoration(
            color: context.colors.card,
            borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(StringsFil.termsQuiz, style: text.titleSmall),
              const SizedBox(height: AlalayTheme.space12),
              Wrap(
                spacing: AlalayTheme.space8,
                children: [
                  PillChip(
                    label: StringsFil.quizPhone,
                    selected: _quizRight == true,
                    onTap: () => setState(() => _quizRight = true),
                  ),
                  PillChip(
                    label: StringsFil.quizInternet,
                    selected: _quizRight == false,
                    onTap: () => setState(() => _quizRight = false),
                  ),
                ],
              ),
              if (_quizRight != null) ...[
                const SizedBox(height: AlalayTheme.space8),
                Text(
                  _quizRight! ? StringsFil.quizRight : StringsFil.quizWrong,
                  style: text.bodySmall,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AlalayTheme.space12),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text(StringsFil.termsReadAll, style: text.titleSmall),
          children: [
            Text(StringsFil.consentBody, style: text.bodyMedium),
            const SizedBox(height: AlalayTheme.space8),
            Text(StringsFil.consentFormNote, style: text.bodySmall),
          ],
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: c.consentAccepted,
          onChanged: (v) => c.setConsent(v ?? false),
          title: Text(StringsFil.consentCheck, style: text.bodyMedium),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-02
class _ReadingStep extends StatelessWidget {
  const _ReadingStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final base = Theme.of(context).textTheme.bodyMedium!;
    final chosen = c.chosenTextSize ?? c.settings.textSize;
    // Each sample is drawn at its own absolute size, ignoring the current
    // text scale, so the senior compares true sizes.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final size in SetupController.readingOptions) ...[
            Semantics(
              button: true,
              selected: chosen == size,
              label: '${StringsFil.readingSample}, laki ${size}x',
              excludeSemantics: true,
              child: OptionTile(
                outlined: true,
                selected: chosen == size,
                onTap: () => c.chooseTextSize(size),
                child: Text(
                  StringsFil.readingSample,
                  style: plainStyle(base)
                      .copyWith(fontSize: base.fontSize! * size),
                ),
              ),
            ),
            const SizedBox(height: AlalayTheme.space12),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- SU-03
class _ListeningStep extends StatelessWidget {
  const _ListeningStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final s = c.settings;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          label: StringsFil.pakinggan,
          excludeSemantics: true,
          child: Material(
            color: context.colors.card,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: c.playSample,
              child: Padding(
                padding: const EdgeInsets.all(AlalayTheme.space8),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AlalayTheme.accent,
                        shape: BoxShape.circle,
                      ),
                      child: const AlalayIcon(
                        AlalayGlyph.play,
                        color: AlalayTheme.onAccent,
                      ),
                    ),
                    const SizedBox(width: AlalayTheme.space16),
                    Expanded(
                      child: Text(
                        StringsFil.pakinggangBoses,
                        style: text.titleSmall,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: AlalayTheme.space20),
        Text(StringsFil.volumeLabel, style: text.titleSmall),
        Row(
          children: [
            const AlalayIcon(AlalayGlyph.volume, size: 20),
            Expanded(
              child: Slider(
                value: s.volume.clamp(0.0, 1.0),
                onChanged: c.setVolumeValue,
                onChangeEnd: (_) => c.playSample(),
              ),
            ),
            const AlalayIcon(AlalayGlyph.volume, size: 20),
          ],
        ),
        const SizedBox(height: AlalayTheme.space12),
        Text(StringsFil.bilis, style: text.titleSmall),
        const SizedBox(height: AlalayTheme.space8),
        PillSegments(
          labels: StringsFil.rateNames,
          selected: c.ratePreset,
          onSelected: c.chooseRatePreset,
        ),
        const SizedBox(height: AlalayTheme.space20),
        Text(StringsFil.tono, style: text.titleSmall),
        const SizedBox(height: AlalayTheme.space8),
        PillSegments(
          labels: StringsFil.pitchNames,
          selected: c.pitchPreset,
          onSelected: c.choosePitchPreset,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-08
/// The Filipino voice / speech pack check, and the offline Lai model when
/// this build has one to download.
class _DownloadsStep extends StatelessWidget {
  const _DownloadsStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final v = c.voice;
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton.icon(
          icon: const Icon(Icons.fact_check, color: AlalayTheme.onPrimary),
          label: const Text(StringsFil.suriin),
          onPressed: c.runVoiceCheck,
        ),
        const SizedBox(height: AlalayTheme.space16),
        StatusRow(label: StringsFil.filipinoVoice, value: v.filipinoVoice),
        StatusRow(
          label: StringsFil.filipinoRecognizer,
          value: v.filipinoRecognizer,
        ),
        StatusRow(label: StringsFil.offlinePack, value: v.offlinePack),
        const SizedBox(height: AlalayTheme.space16),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: context.colors.confirm,
          ),
          icon: AlalayIcon(
            c.testingSpeech ? AlalayGlyph.volume : AlalayGlyph.mic,
            color: AlalayTheme.onPrimary,
          ),
          label: Text(
            c.testingSpeech
                ? StringsFil.nakikinig
                : StringsFil.subukanMagsalita,
          ),
          onPressed: c.testingSpeech ? null : c.testSpeech,
        ),
        if (c.heard.isNotEmpty) ...[
          const SizedBox(height: AlalayTheme.space12),
          Text(
            ReplyTemplates.speechTestHeard(c.heard),
            style: text.titleMedium,
          ),
        ],
        const SizedBox(height: AlalayTheme.space16),
        Text(StringsFil.voiceMissingHelp, style: text.bodySmall),
        const SizedBox(height: AlalayTheme.space16),
        const OfflineModelRow(),
      ],
    );
  }
}

// ---------------------------------------------------------------- SU-07
/// One compact row per permission with a checkbox on the right. A tap asks
/// for the permission (the reason is spoken first); the box spins while the
/// request is open, then shows a check.
class _PermissionsStep extends StatelessWidget {
  const _PermissionsStep();

  static String labelFor(AppPermission p) => switch (p) {
    AppPermission.camera => StringsFil.permCamera,
    AppPermission.microphone => StringsFil.permMicrophone,
    AppPermission.notifications => StringsFil.permNotifications,
    AppPermission.exactAlarms => StringsFil.permExactAlarms,
    AppPermission.fullScreenAlerts => StringsFil.permFullScreen,
    AppPermission.batteryExemption => StringsFil.permBattery,
  };

  static String whyFor(AppPermission p) => switch (p) {
    AppPermission.camera => StringsFil.permCameraWhy,
    AppPermission.microphone => StringsFil.permMicrophoneWhy,
    AppPermission.notifications => StringsFil.permNotificationsWhy,
    AppPermission.exactAlarms => StringsFil.permExactAlarmsWhy,
    AppPermission.fullScreenAlerts => StringsFil.permFullScreenWhy,
    AppPermission.batteryExemption => StringsFil.permBatteryWhy,
  };

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final order = SetupController.permissionOrder;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: context.colors.card,
        borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < order.length; i++) ...[
            if (i > 0) const Divider(height: 1),
            _PermissionRow(
              permission: order[i],
              title: labelFor(order[i]),
              reason: whyFor(order[i]),
              optional: !SetupController.isRequired(order[i]),
              granted: c.isGranted(order[i]),
              busy: c.isPending(order[i]),
              needsFix: c.needsFix == order[i],
              onTap: () => c.togglePermission(order[i]),
              onOpenSettings: c.openPhoneSettings,
            ),
          ],
        ],
      ),
    );
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.permission,
    required this.title,
    required this.reason,
    required this.optional,
    required this.granted,
    required this.busy,
    required this.needsFix,
    required this.onTap,
    required this.onOpenSettings,
  });

  final AppPermission permission;
  final String title;
  final String reason;
  final bool optional;
  final bool granted;
  final bool busy;
  final bool needsFix;
  final VoidCallback onTap;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: context.colors.inkMuted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          checked: granted,
          button: true,
          label: '$title. $reason',
          excludeSemantics: true,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AlalayTheme.minButtonHeight,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AlalayTheme.space16,
                  vertical: AlalayTheme.space12,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AlalayTheme.space8,
                            runSpacing: AlalayTheme.space4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(title, style: text.titleSmall),
                              if (optional)
                                const TagPill(label: StringsFil.opsyonal),
                            ],
                          ),
                          const SizedBox(height: AlalayTheme.space4),
                          Text(reason, style: muted),
                        ],
                      ),
                    ),
                    const SizedBox(width: AlalayTheme.space12),
                    _PermissionCheck(granted: granted, busy: busy),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (needsFix)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.space16,
              0,
              AlalayTheme.space16,
              AlalayTheme.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ReplyTemplates.permissionDenied, style: text.bodySmall),
                TextButton.icon(
                  icon: const Icon(Icons.settings),
                  label: const Text(StringsFil.buksanSettings),
                  onPressed: onOpenSettings,
                ),
              ],
            ),
          ),
        if (permission == AppPermission.batteryExemption && !granted)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AlalayTheme.space16,
              0,
              AlalayTheme.space16,
              AlalayTheme.space12,
            ),
            child: Text(StringsFil.batteryBrandHelp, style: muted),
          ),
      ],
    );
  }
}

/// The checkbox on the right of a permission row: empty, spinning while
/// the permission is being asked, then a yellow box with a check.
class _PermissionCheck extends StatelessWidget {
  const _PermissionCheck({required this.granted, required this.busy});

  final bool granted;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AlalayTheme.radiusCheck);
    final Widget child;
    if (busy) {
      child = const SizedBox(
        key: ValueKey('busy'),
        width: AlalayTheme.checkBox,
        height: AlalayTheme.checkBox,
        child: CircularProgressIndicator(
          strokeWidth: AlalayTheme.spinnerStroke,
          color: AlalayTheme.accent,
        ),
      );
    } else if (granted) {
      child = Container(
        key: const ValueKey('checked'),
        width: AlalayTheme.checkBox,
        height: AlalayTheme.checkBox,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AlalayTheme.accent,
          borderRadius: radius,
        ),
        child: const AlalayIcon(
          AlalayGlyph.check,
          size: AlalayTheme.chevron,
          color: AlalayTheme.onAccent,
        ),
      );
    } else {
      child = Container(
        key: const ValueKey('empty'),
        width: AlalayTheme.checkBox,
        height: AlalayTheme.checkBox,
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(
            color: context.colors.ink,
            width: AlalayTheme.borderThin,
          ),
        ),
      );
    }
    return AnimatedSwitcher(
      duration: AlalayTheme.motionBase,
      switchInCurve: Curves.easeOutBack,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(scale: animation, child: child),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------- Done
class _DoneStep extends StatelessWidget {
  const _DoneStep();

  @override
  Widget build(BuildContext context) {
    final c = context.watch<SetupController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!c.consentAccepted) ...[
          const StatusRow(label: StringsFil.consentMissing, value: false),
          const SizedBox(height: AlalayTheme.space12),
        ],
        const LaiBubble(text: StringsFil.doneBubble),
        const SizedBox(height: AlalayTheme.space12),
        Container(
          padding: const EdgeInsets.all(AlalayTheme.space16),
          decoration: BoxDecoration(
            color: context.colors.card,
            borderRadius: BorderRadius.circular(AlalayTheme.radiusListCard),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(StringsFil.doneTryLabel, style: text.bodySmall),
              const SizedBox(height: AlalayTheme.space4),
              Text(
                '“${StringsFil.doneTryPhrase}”',
                style: plainStyle(text.titleMedium),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
