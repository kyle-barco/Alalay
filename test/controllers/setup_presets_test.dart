import 'package:alalay/models/app_settings.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Setup presets sit inside the allowed ranges', () {
    for (final v in AppSettings.speechRatePresets) {
      expect(
        v,
        inInclusiveRange(AppSettings.minSpeechRate, AppSettings.maxSpeechRate),
      );
    }
    for (final v in AppSettings.pitchPresets) {
      expect(v, inInclusiveRange(AppSettings.minPitch, AppSettings.maxPitch));
    }
    for (final v in AppSettings.textPresets) {
      expect(
        v,
        inInclusiveRange(AppSettings.minTextSize, AppSettings.maxTextSize),
      );
    }
  });
}
