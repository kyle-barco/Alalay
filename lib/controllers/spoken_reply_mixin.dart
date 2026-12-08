import 'dart:async';

import 'package:flutter/foundation.dart';

import '../services/feedback_service.dart';
import '../services/tts_service.dart';

/// What a tap on a caption card does now. Its hint line and corner icon
/// say the same thing (CC-02).
enum CaptionAction {
  /// Speaking at normal speed: replay it slower ("Mas mabagal").
  slower,

  /// Replaying slower: stop speaking.
  stop,

  /// Finished: say it again ("Ulitin").
  repeat,
}

/// Shared "nothing is sound-only" behaviour for controllers (CC-01, CC-02).
///
/// [say] shows the text as a caption, plays a vibration pattern and speaks
/// it. [repeatCaption] and [repeatSlower] power "Ulitin" and "Mas mabagal".
mixin SpokenReplyMixin on ChangeNotifier {
  TtsService get tts;
  FeedbackService get feedback;

  String _caption = '';
  bool _speaking = false;
  bool _slower = false;
  int _serial = 0;
  bool _disposed = false;

  /// The last spoken reply, shown in large text.
  String get caption => _caption;
  bool get isSpeaking => _speaking;

  /// Goes up by one every time something is spoken (a new reply or a
  /// replay), so a listener can tell a new message from a repeated text.
  int get captionSerial => _serial;

  /// True while the caption is being replayed slower ("Mas mabagal").
  bool get spokeSlower => _slower;

  /// True while the screen shows this caption itself (the Basahin camera
  /// hint, the full-screen alarm, a practice question), so Lai's floating
  /// message leaves it alone.
  bool get captionInline => false;

  /// Whether a floating message from this controller is kept in Lai's
  /// "Abiso" history (the history screen's own replies are not).
  bool get captionLogged => true;

  Future<void> say(
    String text, {
    FeedbackPattern pattern = FeedbackPattern.reply,
  }) async {
    _caption = text;
    _speaking = true;
    _slower = false;
    _serial++;
    safeNotify();
    unawaited(feedback.vibrate(pattern));
    await tts.speak(text);
    if (_caption == text) {
      _speaking = false;
      safeNotify();
    }
  }

  /// What a tap on the caption does now: slower while speaking, stop while
  /// replaying slower, again once finished.
  CaptionAction get captionAction {
    if (!_speaking) return CaptionAction.repeat;
    return _slower ? CaptionAction.stop : CaptionAction.slower;
  }

  /// A tap on the caption card ([captionAction]).
  Future<void> tapCaption() => switch (captionAction) {
    CaptionAction.slower => repeatSlower(),
    CaptionAction.stop => stopSpeaking(),
    CaptionAction.repeat => repeatCaption(),
  };

  /// "Ulitin": speak the current caption again.
  Future<void> repeatCaption() => _replay(slower: false);

  /// "Mas mabagal": speak the current caption once, slower.
  Future<void> repeatSlower() => _replay(slower: true);

  Future<void> stopSpeaking() async {
    await tts.stop();
    _speaking = false;
    _slower = false;
    safeNotify();
  }

  Future<void> _replay({required bool slower}) async {
    if (_caption.isEmpty) return;
    _speaking = true;
    _slower = slower;
    _serial++;
    final serial = _serial;
    safeNotify();
    unawaited(feedback.vibrate(FeedbackPattern.reply));
    await tts.speak(_caption, slower: slower);
    // A newer reply or replay owns the state now.
    if (serial != _serial) return;
    _speaking = false;
    _slower = false;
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
