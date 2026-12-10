import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../config/theme.dart';
import '../../../controllers/profile_controller.dart';
import '../../../models/app_settings.dart';
import '../../../utils/strings_fil.dart';
import '../../widgets/pill_segments.dart';

/// The Settings controls shared by the full "Lahat ng setting" page and the
/// one-topic pages opened from Profile, so the two can never drift apart.

/// A section title over a control.
class SettingsLabel extends StatelessWidget {
  const SettingsLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      top: AlalayTheme.space20,
      bottom: AlalayTheme.space8,
    ),
    child: Text(text, style: Theme.of(context).textTheme.titleMedium),
  );
}

/// "Laki ng letra": an "A" in each of the three sizes (SE-01).
class TextSizePicker extends StatelessWidget {
  const TextSizePicker({super.key});

  // "A" in three sizes: the picker shows what each size looks like.
  static const _letterSizes = [0.85, 1.0, 1.4];

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsLabel(StringsFil.settingsText),
        PillSegments(
          labels: StringsFil.textPresetNames,
          selected: c.textPreset,
          onSelected: c.setTextPreset,
          children: [
            for (final f in _letterSizes)
              // Colour comes from the segment (ink on yellow).
              Text(
                'A',
                style: TextStyle(fontSize: 15 * f, fontWeight: FontWeight.w500),
              ),
          ],
        ),
      ],
    );
  }
}

/// Lai's voice speed (SE-01). The TTS speaks every reply with it.
class VoiceSpeedPicker extends StatelessWidget {
  const VoiceSpeedPicker({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsLabel(StringsFil.settingsVoiceSpeed),
        PillSegments(
          labels: StringsFil.rateNames,
          selected: c.ratePreset,
          onSelected: c.setRatePreset,
        ),
      ],
    );
  }
}

/// Lai's voice tone, the pitch (SE-01).
class VoiceTonePicker extends StatelessWidget {
  const VoiceTonePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsLabel(StringsFil.settingsVoiceTone),
        PillSegments(
          labels: StringsFil.pitchNames,
          selected: c.pitchPreset,
          onSelected: c.setPitchPreset,
        ),
      ],
    );
  }
}

/// "Itsura ng app": Sistema, Maliwanag or Madilim, with its hint.
class ThemePicker extends StatelessWidget {
  const ThemePicker({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ProfileController>();
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SettingsLabel(StringsFil.settingsTheme),
        PillSegments(
          labels: StringsFil.themeNames,
          selected: c.settings.themeMode.index,
          onSelected: (i) => c.setThemeMode(AppThemeMode.values[i]),
        ),
        Padding(
          padding: const EdgeInsets.only(top: AlalayTheme.space8),
          child: Text(
            StringsFil.themeHint,
            style: text.bodySmall?.copyWith(color: context.colors.inkMuted),
          ),
        ),
      ],
    );
  }
}

/// The full consent agreement, read-only ("Terms at Privacy").
class ConsentText extends StatelessWidget {
  const ConsentText({super.key});

  @override
  Widget build(BuildContext context) => Text(
    StringsFil.consentBody,
    style: Theme.of(context).textTheme.bodyLarge,
  );
}
