import 'package:alalay/services/permission_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('off Android (Chrome, desktop) every permission reads as granted, '
      'so Setup is not stuck', () async {
    final service = ConcretePermissionService(isAndroid: false);
    for (final p in AppPermission.values) {
      expect(await service.status(p), PermissionState.granted);
      expect(await service.request(p), PermissionState.granted);
    }
    expect(await service.openSettings(), isFalse);
  });
}
