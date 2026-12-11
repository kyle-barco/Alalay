import 'dart:async';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../models/parsed_intent.dart';
import '../services/clock.dart';

/// The five tabs, in bar order. Lai sits in the centre and is larger.
enum AppTab { home, library, lai, features, profile }

/// Which tab is showing. Lai's "buksan ang ..." uses [open] in Sprint 2.
class ShellController extends ChangeNotifier {
  ShellController({this._clock = const SystemClock()});

  final Clock _clock;
  AppTab _tab = AppTab.home;
  AppTab? _previousTab;

  /// True for a moment after a tab switch: the navbar shows that the Lai
  /// button can be pulled up. At most once per [AppConfig.laiHintCooldown].
  bool get laiHint => _laiHint;
  bool _laiHint = false;
  DateTime? _hintAt;
  Timer? _hintTimer;

  AppTab get tab => _tab;
  AppTab? get previousTab => _previousTab;
  int get index => _tab.index;

  void select(AppTab tab) {
    if (tab == _tab) return;
    _previousTab = _tab;
    _tab = tab;
    if (tab != AppTab.lai) _maybeHint();
    notifyListeners();
  }

  /// Switches back to the previously active tab, if one exists.
  bool goBackToPreviousTab() {
    final prev = _previousTab;
    if (prev == null || prev == _tab) return false;
    select(prev);
    return true;
  }

  void _maybeHint() {
    final now = _clock.now();
    final last = _hintAt;
    if (last != null && now.difference(last) < AppConfig.laiHintCooldown) {
      return;
    }
    _hintAt = now;
    _laiHint = true;
    _hintTimer?.cancel();
    _hintTimer = Timer(AppConfig.laiHintShow, hideLaiHint);
  }

  /// Ends the pull hint early (the button is being pulled, or time is up).
  void hideLaiHint() {
    _hintTimer?.cancel();
    if (!_laiHint) return;
    _laiHint = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    super.dispose();
  }

  void selectIndex(int index) => select(AppTab.values[index]);

  /// The tab for a screen, or null for screens pushed on top of the shell
  /// (Basahin, Paalala, Sanayin, Pamilya).
  static AppTab? tabFor(AppScreen screen) => switch (screen) {
    AppScreen.home => AppTab.home,
    AppScreen.library => AppTab.library,
    AppScreen.lai => AppTab.lai,
    AppScreen.features => AppTab.features,
    AppScreen.profile => AppTab.profile,
    _ => null,
  };
}
