import 'package:url_launcher/url_launcher.dart';

import '../utils/logger.dart';

/// Opens the phone's dialer with a number filled in ("Tawagan ang pamilya",
/// "911"). The senior presses call; AlalAi never dials by itself and has no
/// CALL_PHONE permission.
///
/// Concrete class; tests subclass it.
class CallService {
  CallService();

  static const String emergencyNumber = '911';

  Future<bool> openDialer(String number) async {
    final cleaned = number.replaceAll(RegExp(r'[^\d+]'), '');
    if (cleaned.isEmpty) return false;
    try {
      return await launchUrl(Uri(scheme: 'tel', path: cleaned));
    } catch (e) {
      AppLogger.warn('Dialer unavailable (${e.runtimeType})');
      return false;
    }
  }
}
