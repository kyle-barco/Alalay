import 'package:flutter/material.dart';

import '../models/app_settings.dart';
import '../models/basahin_start.dart';
import '../models/memory.dart';
import '../models/scanned_document.dart';
import '../utils/strings_fil.dart';
import '../views/screens/basahin/basahin_screen.dart';
import '../views/screens/coming_soon_screen.dart';
import '../views/screens/kasaysayan/kasaysayan_screen.dart';
import '../views/screens/lai_history/lai_history_screen.dart';
import '../views/screens/library/memory_edit_screen.dart';
import '../views/screens/pamilya/pamilya_screen.dart';
import '../views/screens/paalala/paalala_screen.dart';
import '../views/screens/pakinggan/pakinggan_screen.dart';
import '../views/screens/sanayin/sanayin_screen.dart';
import '../views/screens/settings/settings_pages.dart';
import '../views/screens/settings/settings_screen.dart';
import '../views/screens/setup/setup_screen.dart';
import '../views/screens/setup_task/setup_task_screen.dart';
import '../views/screens/shell/main_shell.dart';

/// Named routes and the global navigator key.
///
/// The five tabs live inside [MainShell] (the `home` route). Basahin and the
/// Sprint 2 modules open on top of it. The navigator key lets a
/// notification tap open the Paalala screen when no widget context is at
/// hand.
abstract final class AppRoutes {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  /// Follows which page is on top, for Lai's floating message.
  static final TopRouteObserver observer = TopRouteObserver();

  static const String setup = '/setup';
  static const String home = '/';
  static const String basahin = '/basahin';
  static const String paalala = '/paalala';
  static const String sanayin = '/sanayin';
  static const String pakinggan = '/pakinggan';
  static const String pamilya = '/pamilya';
  static const String researcher = '/researcher';
  static const String settings = '/settings';

  /// One-topic Settings pages, each opened from its own Profile row.
  static const String settingsText = '/settings/text';
  static const String settingsVoice = '/settings/voice';
  static const String settingsTheme = '/settings/theme';
  static const String settingsLock = '/settings/lock';
  static const String settingsPrivacy = '/settings/privacy';
  static const String kasaysayan = '/kasaysayan';
  static const String laiHistory = '/lai-history';

  /// Full-page edit of one Library memory; the [Memory] is the argument.
  static const String memoryEdit = '/memory-edit';

  /// One Home setup card's task; the [SetupTask] is the argument.
  static const String setupTask = '/setup-task';

  static String initialRoute({required bool setupDone}) =>
      setupDone ? home : setup;

  /// Pushes only the first screen (Setup has no Home underneath it).
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRoute) => [
    onGenerateRoute(RouteSettings(name: initialRoute)),
  ];

  static Route<dynamic> onGenerateRoute(RouteSettings route) {
    // Lai's history slides in as a panel from the ☰ (circle wave).
    if (route.name == laiHistory) {
      return LaiHistoryRoute(
        origin: route.arguments is Offset
            ? route.arguments! as Offset
            : Offset.zero,
        settings: route,
      );
    }
    final Widget page = switch (route.name) {
      home => const MainShell(),
      setup => const SetupScreen(),
      basahin => BasahinScreen(
        start: route.arguments is BasahinStart
            ? route.arguments! as BasahinStart
            : const BasahinStart.camera(),
      ),
      // The reminder id arrives as the route argument (alert or tap).
      paalala => PaalalaScreen(
        reminderId: route.arguments is int ? route.arguments as int : null,
      ),
      sanayin => const SanayinScreen(),
      pakinggan => const PakingganScreen(),
      settings => const SettingsScreen(),
      settingsText => const TextSizeSettingsScreen(),
      settingsVoice => const VoiceSettingsScreen(),
      settingsTheme => const ThemeSettingsScreen(),
      settingsLock => const LockSettingsScreen(),
      settingsPrivacy => const PrivacySettingsScreen(),
      kasaysayan => const KasaysayanScreen(),
      memoryEdit => MemoryEditScreen(memory: route.arguments! as Memory),
      setupTask => SetupTaskScreen(task: route.arguments! as SetupTask),
      // Built in Sprint 2.
      pamilya => const PamilyaScreen(),
      researcher => const ComingSoonScreen(title: StringsFil.researcherTitle),
      _ => const MainShell(),
    };
    // Basahin opened from Lai's + button closes with the read document.
    if (route.name == basahin) {
      return MaterialPageRoute<ScannedDocument>(
        builder: (_) => page,
        settings: route,
      );
    }
    return MaterialPageRoute<void>(builder: (_) => page, settings: route);
  }
}

/// Keeps the name of the page route on top, and whether a sheet or dialog
/// is open over it, so Lai's floating message knows if the tab shell, an
/// opened screen or Setup is showing, and never covers a sheet's buttons.
class TopRouteObserver extends NavigatorObserver {
  final ValueNotifier<String?> top = ValueNotifier<String?>(null);
  final ValueNotifier<bool> popupOpen = ValueNotifier<bool>(false);
  final List<Route<dynamic>> _routes = [];
  NavigatorState? _owner;

  void _sync() {
    final pages = _routes.whereType<PageRoute<dynamic>>();
    top.value = pages.isEmpty ? null : pages.last.settings.name;
    popupOpen.value = _routes.isNotEmpty && _routes.last is PopupRoute;
  }

  void _own() {
    // A new app (each widget test) starts a fresh list.
    if (!identical(navigator, _owner)) {
      _owner = navigator;
      _routes.clear();
    }
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _own();
    _routes.add(route);
    _sync();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _own();
    _routes.remove(route);
    _sync();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _own();
    _routes.remove(route);
    _sync();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    _own();
    final at = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (at >= 0) _routes.removeAt(at);
    if (newRoute != null) {
      _routes.insert(at >= 0 ? at : _routes.length, newRoute);
    }
    _sync();
  }
}
