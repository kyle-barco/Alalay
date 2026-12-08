import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../utils/logger.dart';
import 'lai_controller.dart';
import 'shell_controller.dart';
import 'spoken_reply_mixin.dart';

export 'spoken_reply_mixin.dart' show CaptionAction;

/// Lai's one floating message outside the chat page (CC-01).
///
/// Follows every speaking controller and floats the newest thing said,
/// above the navbar or at the bottom of an opened screen. It hides a short
/// while after speech ends, at once on a drag down, and never on the Lai
/// tab, in first-run Setup, or while a screen shows the caption itself
/// ([SpokenReplyMixin.captionInline]). It also owns the navbar Lai button:
/// a tap talks to Lai in place, a drag up opens the chat.
class AssistantBubbleController extends ChangeNotifier {
  AssistantBubbleController({
    required this._lai,
    required this._shell,
    required List<SpokenReplyMixin> sources,
    this._logNotices = true,
    this._hold = AppConfig.bubbleHold,
  }) {
    _sources = [_lai, ...sources];
    for (final s in _sources) {
      // Whatever was said before the app started watching stays unshown.
      _seen[s] = s.captionSerial;
      void listener() => _onSource(s);
      _listeners[s] = listener;
      s.addListener(listener);
    }
    _shell.addListener(_onShell);
  }

  final LaiController _lai;
  final ShellController _shell;
  final Duration _hold;

  /// Whether messages shown away from the Lai page are kept in her chat.
  final bool _logNotices;
  String? _lastLogged;
  late final List<SpokenReplyMixin> _sources;
  final Map<SpokenReplyMixin, int> _seen = {};
  final Map<SpokenReplyMixin, VoidCallback> _listeners = {};

  SpokenReplyMixin? _current;
  bool _shown = false;
  bool _onShellScreen = true;
  bool _inSetup = false;
  bool _popupOpen = false;
  bool _dismissing = false;
  Timer? _timer;
  bool _disposed = false;

  /// True when the screen on top is the tab shell (the message sits above
  /// the navbar); false on an opened screen (it sits at the bottom).
  bool get onShell => _onShellScreen;

  /// The Lai chat page and first-run Setup never float the message, and it
  /// steps aside while a sheet or dialog is open so it never covers their
  /// buttons (the urgent call sheet among them).
  bool get suppressed =>
      _inSetup || _popupOpen || (_onShellScreen && _shell.tab == AppTab.lai);

  bool get visible {
    final c = _current;
    return _shown &&
        c != null &&
        !suppressed &&
        !c.captionInline &&
        c.caption.isNotEmpty;
  }

  String get text => _current?.caption ?? '';
  bool get speaking => _current?.isSpeaking ?? false;

  /// Lai is waiting for "Oo" or "Hindi" (CC-03): the message shows the two
  /// answers and stays until one is chosen.
  bool get asking => identical(_current, _lai) && _lai.pendingQuestion != null;

  CaptionAction get action => _current?.captionAction ?? CaptionAction.repeat;

  /// The route on top changed (from the overlay's navigator observer).
  void setScreen({
    required bool onShell,
    required bool inSetup,
    bool popupOpen = false,
  }) {
    if (onShell == _onShellScreen &&
        inSetup == _inSetup &&
        popupOpen == _popupOpen) {
      return;
    }
    _onShellScreen = onShell;
    _inSetup = inSetup;
    _popupOpen = popupOpen;
    _notify();
  }

  /// A tap on the message: slower, then stop, then again (CC-02).
  Future<void> tap() async => _current?.tapCaption();

  /// A drag down: hide now and stop speaking. An open Oo / Hindi question
  /// counts as "Hindi", so nothing is saved (CC-03).
  Future<void> dismiss() async {
    final c = _current;
    _shown = false;
    _timer?.cancel();
    _notify();
    if (c == null) return;
    _dismissing = true;
    try {
      if (asking) await _lai.cancel();
      await c.stopSpeaking();
    } finally {
      for (final s in _sources) {
        _seen[s] = s.captionSerial;
      }
      _dismissing = false;
    }
  }

  /// A tap on the navbar Lai button talks to Lai (CH-01): in place on
  /// another tab, and as the chat page's mic on the Lai tab.
  Future<void> laiButtonTapped() => _lai.listen();

  /// A drag up on the Lai button, the message or the listening card.
  void openChat() {
    _shown = false;
    _timer?.cancel();
    if (_lai.listening) unawaited(_lai.cancelListening());
    _shell.select(AppTab.lai);
    _notify();
  }

  /// Keeps what another screen's Lai said in her chat as an "Abiso"
  /// notice. Lai's own replies are already there; a replay of the same
  /// words is not kept twice.
  void _record(SpokenReplyMixin s) {
    final text = s.caption;
    if (!_logNotices ||
        identical(s, _lai) ||
        !s.captionLogged ||
        text == _lastLogged) {
      return;
    }
    _lastLogged = text;
    unawaited(_save(text));
  }

  Future<void> _save(String text) async {
    try {
      await _lai.addNotice(text);
    } catch (e, stack) {
      AppLogger.error('Abiso not saved', e, stack);
    }
  }

  void _onSource(SpokenReplyMixin s) {
    final serial = s.captionSerial;
    if (serial != _seen[s]) {
      _seen[s] = serial;
      // What Lai says on her own page is read there; it never floats
      // later, when another screen opens.
      final onLaiPage = _onShellScreen && _shell.tab == AppTab.lai;
      if (!_dismissing &&
          !s.captionInline &&
          s.caption.isNotEmpty &&
          !(onLaiPage && identical(s, _lai))) {
        _current = s;
        _shown = true;
        _record(s);
      }
    }
    if (identical(s, _current)) {
      _schedule();
      _notify();
    }
  }

  void _onShell() => _notify();

  /// Hides the message [_hold] after the speech ends, unless Lai is still
  /// waiting for an answer.
  void _schedule() {
    _timer?.cancel();
    final c = _current;
    if (!_shown || c == null || c.isSpeaking || asking) return;
    _timer = Timer(_hold, () {
      _shown = false;
      _notify();
    });
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    for (final s in _sources) {
      s.removeListener(_listeners[s]!);
    }
    _shell.removeListener(_onShell);
    super.dispose();
  }
}
