import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/feedback_service.dart';
import '../services/tts_service.dart';

/// Shared "nothing is sound-only" behaviour for controllers (CC-01, CC-02).
///
/// [say] shows the text as a caption, plays a vibration pattern and speaks
/// it. [repeatCaption] and [repeatSlower] power "Ulitin" and "Mas mabagal".
mixin SpokenReplyMixin on ChangeNotifier {
  TtsService get tts;
  FeedbackService get feedback;

  String _caption = '';
  bool _speaking = false;
  bool _disposed = false;

  /// The last spoken reply, shown in large text.
  String get caption => _caption;
  bool get isSpeaking => _speaking;

  Future<void> say(
    String text, {
    FeedbackPattern pattern = FeedbackPattern.reply,
  }) async {
    _caption = text;
    _speaking = true;
    safeNotify();
    unawaited(feedback.vibrate(pattern));
    await tts.speak(text);
    if (_caption == text) {
      _speaking = false;
      safeNotify();
    }
  }

  /// "Ulitin": speak the current caption again.
  Future<void> repeatCaption() => _replay(slower: false);

  /// "Mas mabagal": speak the current caption once, slower.
  Future<void> repeatSlower() => _replay(slower: true);

  Future<void> stopSpeaking() async {
    await tts.stop();
    _speaking = false;
    safeNotify();
  }

  Future<void> _replay({required bool slower}) async {
    if (_caption.isEmpty) return;
    _speaking = true;
    safeNotify();
    unawaited(feedback.vibrate(FeedbackPattern.reply));
    await tts.speak(_caption, slower: slower);
    _speaking = false;
    safeNotify();
  }

  /// notifyListeners() that is safe after an async gap.
  @protected
  void safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(tts.stop());
    super.dispose();
  }
}
