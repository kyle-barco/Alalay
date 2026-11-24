/// Measurements from one low-resolution preview frame.
class FrameStats {
  const FrameStats({
    required this.brightness,
    required this.lineCount,
    required this.medianLineHeight,
  });

  /// Average luma, 0 (black) to 255 (white).
  final double brightness;

  /// Lines of text ML Kit found in the frame.
  final int lineCount;

  /// Median line height as a share of the frame height (0.0 to 1.0).
  final double medianLineHeight;
}

/// What Basahin tells the senior about the camera view.
enum CameraHint {
  /// Too dark: Basahin turns on the light ("Bubuksan ko ang ilaw").
  tooDark,

  /// Text is too small: "Ilapit pa po nang kaunti".
  tooFar,

  /// No text in view yet.
  noText,

  /// Good enough to capture.
  ready,
}

/// Turns frame measurements into one spoken hint (pure Dart, unit-tested).
///
/// The thresholds are starting values; tune them on the test phones.
class GuidanceRules {
  const GuidanceRules();

  /// Average luma below this is too dark to read.
  static const double darkThreshold = 60;

  /// Lines shorter than this share of the frame height are too small for
  /// reliable OCR from a still photo.
  static const double minLineHeight = 0.022;

  CameraHint evaluate(FrameStats stats) {
    if (stats.brightness < darkThreshold) return CameraHint.tooDark;
    if (stats.lineCount == 0) return CameraHint.noText;
    if (stats.medianLineHeight < minLineHeight) return CameraHint.tooFar;
    return CameraHint.ready;
  }

  /// Median of [values], or 0 for an empty list.
  static double median(List<double> values) {
    if (values.isEmpty) return 0;
    final sorted = [...values]..sort();
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) / 2;
  }
}
