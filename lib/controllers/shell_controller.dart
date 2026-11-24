import 'package:flutter/foundation.dart';

import '../models/parsed_intent.dart';

/// The five tabs, in bar order. Lai sits in the centre and is larger.
enum AppTab { home, library, lai, features, profile }

/// Which tab is showing. Lai's "buksan ang ..." uses [open] in Sprint 2.
class ShellController extends ChangeNotifier {
  AppTab _tab = AppTab.home;

  AppTab get tab => _tab;
  int get index => _tab.index;

  void select(AppTab tab) {
    if (tab == _tab) return;
    _tab = tab;
    notifyListeners();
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
