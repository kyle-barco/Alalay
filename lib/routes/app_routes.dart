import 'package:flutter/material.dart';

import '../utils/strings_fil.dart';
import '../views/screens/basahin/basahin_screen.dart';
import '../views/screens/coming_soon_screen.dart';
import '../views/screens/paalala/paalala_screen.dart';
import '../views/screens/sanayin/sanayin_screen.dart';
import '../views/screens/setup/setup_screen.dart';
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

  static const String setup = '/setup';
  static const String home = '/';
  static const String basahin = '/basahin';
  static const String paalala = '/paalala';
  static const String sanayin = '/sanayin';
  static const String pamilya = '/pamilya';
  static const String researcher = '/researcher';

  static String initialRoute({required bool setupDone}) =>
      setupDone ? home : setup;

  /// Pushes only the first screen (Setup has no Home underneath it).
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRoute) => [
    onGenerateRoute(RouteSettings(name: initialRoute)),
  ];

  static Route<dynamic> onGenerateRoute(RouteSettings route) {
    final Widget page = switch (route.name) {
      home => const MainShell(),
      setup => const SetupScreen(),
      basahin => const BasahinScreen(),
      // The reminder id arrives as the route argument (alert or tap).
      paalala => PaalalaScreen(
        reminderId: route.arguments is int ? route.arguments as int : null,
      ),
      sanayin => const SanayinScreen(),
      // Built in Sprint 2.
      pamilya => const ComingSoonScreen(title: StringsFil.pamilyaTitle),
      researcher => const ComingSoonScreen(title: StringsFil.researcherTitle),
      _ => const MainShell(),
    };
    return MaterialPageRoute<void>(builder: (_) => page, settings: route);
  }
}
