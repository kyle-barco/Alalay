import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/feedback_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';

/// Reads the current screen's displayed text aloud sequentially, card by card
/// and line by line, from top to bottom.
///
/// Shared across every screen that shows the header speaker button. Tapping
/// the speaker button while reading stops playback immediately.
class ScreenReaderController extends ChangeNotifier {
  ScreenReaderController({required this._tts, required this._feedback});

  final TtsService _tts;
  final FeedbackService _feedback;

  bool _reading = false;
  int _runId = 0;
  bool _disposed = false;

  /// True while the screen reader is actively speaking.
  bool get isReading => _reading;

  /// Starts reading [lines] sequentially from top to bottom, or stops
  /// immediately if already reading.
  Future<void> toggle(List<String> lines) async {
    if (_reading) {
      await stop();
      return;
    }
    await readLines(lines);
  }

  /// Reads [lines] sequentially in order, skipping blank entries.
  /// Starting a new read cancels any in-progress read first.
  Future<void> readLines(List<String> lines) async {
    final readable = lines
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList(growable: false);
    if (readable.isEmpty) return;

    final run = ++_runId;
    _reading = true;
    _safeNotify();
    unawaited(_feedback.vibrate(FeedbackPattern.reply));

    try {
      for (final line in readable) {
        if (_disposed || _runId != run) break;
        await _tts.speak(line);
      }
    } catch (e, stack) {
      AppLogger.error('Screen reader failed', e, stack);
    } finally {
      if (_runId == run) {
        _reading = false;
        _safeNotify();
      }
    }
  }

  /// Stops reading immediately and restores the idle state.
  Future<void> stop() async {
    if (!_reading) return;
    _runId++;
    _reading = false;
    _safeNotify();
    try {
      await _tts.stop();
    } catch (e, stack) {
      AppLogger.error('Screen reader stop failed', e, stack);
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _runId++;
    if (_reading) {
      _reading = false;
      unawaited(_tts.stop());
    }
    super.dispose();
  }
}
