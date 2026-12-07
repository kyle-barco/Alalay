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
}

/// The real permissions, through permission_handler. Full-screen alerts use
/// a small platform channel in MainActivity.kt, because Android 14 exposes
/// that check only through NotificationManager.canUseFullScreenIntent().
///
/// Only Android has these permissions. Anywhere else (the web build in
/// Chrome, a desktop run) every permission reads as granted, so Setup is
/// not stuck on requests the platform cannot answer.
class ConcretePermissionService implements PermissionService {
  ConcretePermissionService({bool? isAndroid})
    : _isAndroid =
          isAndroid ??
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.android);

  final bool _isAndroid;

  static const MethodChannel _system = MethodChannel(
    'com.alalayai.alalay/system',
  );

  @override
  Future<PermissionState> status(AppPermission permission) async {
    if (!_isAndroid) return PermissionState.granted;
    try {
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
    if (!_isAndroid) return PermissionState.granted;
    try {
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
    if (!_isAndroid) return false;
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

  static PermissionState _map(PermissionStatus status) {
    if (status.isGranted || status.isLimited) return PermissionState.granted;
    if (status.isPermanentlyDenied || status.isRestricted) {
      return PermissionState.blocked;
    }
    return PermissionState.denied;
  }
}
