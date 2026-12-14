import 'package:alalay/services/permission_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('off Android (Chrome, desktop) every permission reads as granted, '
      'so Setup is not stuck', () async {
    final service = ConcretePermissionService(isAndroid: false, isIOS: false);
    for (final p in AppPermission.values) {
      expect(await service.status(p), PermissionState.granted);
      expect(await service.request(p), PermissionState.granted);
    }
    expect(await service.openSettings(), isFalse);
  });

  group('on an iPhone', () {
    final service = ConcretePermissionService(isAndroid: false, isIOS: true);

    test('only camera, microphone and notifications apply', () {
      expect(AppPermission.values.where(service.appliesHere), [
        AppPermission.camera,
        AppPermission.microphone,
        AppPermission.notifications,
      ]);
    });

    test('Android-only permissions read as granted without asking', () async {
      for (final p in [
        AppPermission.exactAlarms,
        AppPermission.batteryExemption,
        AppPermission.fullScreenAlerts,
      ]) {
        expect(await service.status(p), PermissionState.granted);
        expect(await service.request(p), PermissionState.granted);
      }
    });
  });

  test('Android and the web dev run keep every Setup row', () {
    for (final service in [
      ConcretePermissionService(isAndroid: true, isIOS: false),
      ConcretePermissionService(isAndroid: false, isIOS: false),
    ]) {
      expect(AppPermission.values.every(service.appliesHere), isTrue);
    }
  });
}
