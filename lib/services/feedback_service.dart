import 'package:vibration/vibration.dart';

import '../utils/logger.dart';

/// Vibration patterns, one per kind of output (CC-01, PA-02).
enum FeedbackPattern {
  /// Any spoken reply.
  reply([0, 120]),

  /// A question that needs "Oo" or "Hindi" (repeat-back).
  confirm([0, 120, 120, 120]),

  /// Something was saved or done.
  success([0, 250]),

  /// Something went wrong or was not understood.
  error([0, 80, 80, 80, 80, 80]),

  /// Medicine reminder: three long pulses.
  medicine([0, 600, 300, 600, 300, 600]),

  /// Appointment or bill reminder: two long, one short.
  appointment([0, 800, 400, 800, 400, 200]),

  /// Urgent words: strong repeated pulses.
  urgent([0, 1000, 200, 1000, 200, 1000]);

  const FeedbackPattern(this.timings);

  /// Off/on timings in milliseconds, starting with a pause.
  final List<int> timings;
}

/// Plays vibration patterns. Concrete: tests subclass it (see FakeFeedback).
class FeedbackService {
  FeedbackService();

  bool enabled = true;
  bool? _hasVibrator;

  Future<void> vibrate(FeedbackPattern pattern) async {
    if (!enabled) return;
    try {
      _hasVibrator ??= await Vibration.hasVibrator();
      if (_hasVibrator != true) return;
      await Vibration.vibrate(pattern: pattern.timings);
    } catch (e) {
      // Missing vibrator or plugin (for example in tests): stay silent.
      AppLogger.warn('Vibration unavailable: $e');
      _hasVibrator = false;
    }
  }
}
