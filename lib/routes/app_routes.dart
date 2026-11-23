import 'package:flutter/material.dart';

import '../utils/strings_fil.dart';
import '../views/screens/coming_soon_screen.dart';
import '../views/screens/home/home_screen.dart';
import '../views/screens/setup/setup_screen.dart';

/// Named routes and the global navigator key.
///
/// The navigator key lets a notification tap open the Paalala screen even
/// when no widget context is at hand.
abstract final class AppRoutes {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static const String setup = '/setup';
  static const String home = '/';
  static const String basahin = '/basahin';
  static const String usapan = '/usapan';
  static const String mgaAlaala = '/mga-alaala';
  static const String paalala = '/paalala';
  static const String sanayin = '/sanayin';
  static const String settings = '/settings';
  static const String researcher = '/researcher';

  static String initialRoute({required bool setupDone}) =>
      setupDone ? home : setup;

  /// Pushes only the first screen (Setup has no Home underneath it).
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRoute) => [
    onGenerateRoute(RouteSettings(name: initialRoute)),
  ];

  static Route<dynamic> onGenerateRoute(RouteSettings route) {
    final Widget page = switch (route.name) {
      home => const HomeScreen(),
      setup => const SetupScreen(),
      // Screens below are built in later phases.
      basahin => const ComingSoonScreen(title: StringsFil.basahinTitle),
      usapan => const ComingSoonScreen(title: StringsFil.usapanTitle),
      mgaAlaala => const ComingSoonScreen(title: StringsFil.mgaAlaalaTitle),
      paalala => const ComingSoonScreen(title: StringsFil.paalalaTitle),
      sanayin => const ComingSoonScreen(title: StringsFil.sanayinTitle),
      settings => const ComingSoonScreen(title: StringsFil.settingsTitle),
      researcher => const ComingSoonScreen(title: StringsFil.researcherTitle),
      _ => const HomeScreen(),
    };
    return MaterialPageRoute<void>(builder: (_) => page, settings: route);
  }
}
