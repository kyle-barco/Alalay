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
  String? _currentLine;
  int? _currentIndex;
  int _runId = 0;
  bool _disposed = false;

  /// True while the screen reader is actively speaking.
  bool get isReading => _reading;

  /// The line currently being spoken, or null when idle.
  String? get currentLine => _currentLine;

  /// Zero-based index of [currentLine] in the active read sequence, or null.
  int? get currentIndex => _currentIndex;

  /// True when [text] is the exact line currently being read aloud.
  bool isSpeakingLine(String text) =>
      _reading && _currentLine != null && _currentLine == text.trim();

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
      for (var i = 0; i < readable.length; i++) {
        if (_disposed || _runId != run) break;
        _currentIndex = i;
        _currentLine = readable[i];
        _safeNotify();
        await _tts.speak(readable[i]);
      }
    } catch (e, stack) {
      AppLogger.error('Screen reader failed', e, stack);
    } finally {
      if (_runId == run) {
        _reading = false;
        _currentLine = null;
        _currentIndex = null;
        _safeNotify();
      }
    }
  }

  /// Stops reading immediately and restores the idle state.
  Future<void> stop() async {
    if (!_reading) return;
    _runId++;
    _reading = false;
    _currentLine = null;
    _currentIndex = null;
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
      _currentLine = null;
      _currentIndex = null;
      unawaited(_tts.stop());
    }
    super.dispose();
  }
}
