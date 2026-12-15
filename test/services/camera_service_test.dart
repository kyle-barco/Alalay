import 'package:alalay/services/camera_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('averageLuma (spoken "too dark" guidance)', () {
    test('Android NV21: the sampled Y bytes are averaged as they are', () {
      final bytes = List<int>.filled(64, 200);
      expect(CameraService.averageLuma(bytes), 200);
    });

    test('iPhone BGRA: a warm yellow page reads bright, not by its blue', () {
      // B=40, G=220, R=250, A=255 for every pixel.
      final bytes = [
        for (var i = 0; i < 16; i++) ...[40, 220, 250, 255],
      ];
      final luma = CameraService.averageLuma(bytes, bgra: true);
      expect(luma, closeTo(0.114 * 40 + 0.587 * 220 + 0.299 * 250, 0.01));
      expect(luma, greaterThan(200));
    });

    test('an empty frame reads 0', () {
      expect(CameraService.averageLuma(const []), 0);
      expect(CameraService.averageLuma(const [], bgra: true), 0);
    });
  });
}
