import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/app_permission.dart';
import '../utils/logger.dart';

export '../models/app_permission.dart';

/// Checks and requests runtime permissions.
abstract class PermissionService {
  Future<PermissionState> status(AppPermission permission);

  /// Requests [permission]. Exact alarms, full-screen alerts and battery
  /// exemption open a system screen; check [status] again when the app
  /// resumes.
  Future<PermissionState> request(AppPermission permission);

  /// Opens this app's page in the phone's Settings.
  Future<bool> openSettings();

  /// False for a permission this platform does not have (exact alarms,
  /// battery exemption and full-screen alerts exist only on Android), so
  /// Setup does not show a row for it.
  bool appliesHere(AppPermission permission);
}

/// The real permissions, through permission_handler. Full-screen alerts use
/// a small platform channel in MainActivity.kt, because Android 14 exposes
/// that check only through NotificationManager.canUseFullScreenIntent().
///
/// Android has all of them. iOS has camera, microphone and notifications;
/// there the microphone also needs speech recognition, because iOS asks for
/// both before it turns speech into text. Anywhere else (the web build in
/// Chrome, a desktop run) and for a permission the platform does not have,
/// the permission reads as granted, so Setup is not stuck on requests the
/// platform cannot answer.
class ConcretePermissionService implements PermissionService {
  ConcretePermissionService({bool? isAndroid, bool? isIOS})
    : _isAndroid =
          isAndroid ??
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android),
      _isIOS =
          isIOS ?? (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS);

  final bool _isAndroid;
  final bool _isIOS;

  static const Set<AppPermission> _iosPermissions = {
    AppPermission.camera,
    AppPermission.microphone,
    AppPermission.notifications,
  };

  /// Only iOS hides rows. The web and desktop dev runs keep every row (each
  /// reads as granted) so they show the Android Setup screen.
  @override
  bool appliesHere(AppPermission permission) =>
      !_isIOS || _iosPermissions.contains(permission);

  /// Whether to ask the platform at all.
  bool _asks(AppPermission permission) =>
      (_isAndroid || _isIOS) && appliesHere(permission);

  static const MethodChannel _system = MethodChannel(
    'com.alalayai.alalay/system',
  );

  @override
  Future<PermissionState> status(AppPermission permission) async {
    if (!_asks(permission)) return PermissionState.granted;
    try {
      if (_isIOS && permission == AppPermission.microphone) {
        return _weaker(
          _map(await Permission.microphone.status),
          _map(await Permission.speech.status),
        );
      }
      if (permission == AppPermission.fullScreenAlerts) {
        final ok = await _system.invokeMethod<bool>('canUseFullScreenIntent');
        return (ok ?? true) ? PermissionState.granted : PermissionState.denied;
      }
      return _map(await _handler(permission).status);
    } catch (e) {
      AppLogger.warn('Permission status failed for $permission: $e');
      return PermissionState.denied;
    }
  }

  @override
  Future<PermissionState> request(AppPermission permission) async {
    if (!_asks(permission)) return PermissionState.granted;
    try {
      if (_isIOS && permission == AppPermission.microphone) {
        final mic = _map(await Permission.microphone.request());
        if (mic != PermissionState.granted) return mic;
        return _weaker(mic, _map(await Permission.speech.request()));
      }
      if (permission == AppPermission.fullScreenAlerts) {
        if (await status(permission) == PermissionState.granted) {
          return PermissionState.granted;
        }
        await _system.invokeMethod<void>('openFullScreenIntentSettings');
        return await status(permission);
      }
      return _map(await _handler(permission).request());
    } catch (e) {
      AppLogger.warn('Permission request failed for $permission: $e');
      return PermissionState.denied;
    }
  }

  @override
  Future<bool> openSettings() async {
    if (!_isAndroid && !_isIOS) return false;
    try {
      return await openAppSettings();
    } catch (_) {
      return false;
    }
  }

  static Permission _handler(AppPermission permission) => switch (permission) {
    AppPermission.camera => Permission.camera,
    AppPermission.microphone => Permission.microphone,
    AppPermission.notifications => Permission.notification,
    AppPermission.exactAlarms => Permission.scheduleExactAlarm,
    AppPermission.batteryExemption => Permission.ignoreBatteryOptimizations,
    AppPermission.fullScreenAlerts => throw StateError('Uses platform channel'),
  };

  /// The less useful of two states: blocked, then denied, then granted.
  static PermissionState _weaker(PermissionState a, PermissionState b) =>
      a.index > b.index ? a : b;

  static PermissionState _map(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return PermissionState.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return PermissionState.blocked;
    }
    return PermissionState.denied;
  }
}
