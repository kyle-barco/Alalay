import 'dart:async';
import 'dart:io';
import 'dart:ui' show Size;

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;
import 'package:image_picker/image_picker.dart';

import '../utils/logger.dart';
import 'camera_guidance.dart';
import 'ocr_service.dart';

/// The back camera for Basahin: preview, still capture, torch, and
/// low-resolution frames sampled about twice a second for spoken guidance.
///
/// Concrete class; tests subclass it. The [controller] is handed to the
/// view only to draw the preview.
class CameraService {
  CameraService(this._ocr, [ImagePicker? picker]) : _picker = picker;

  /// How often a preview frame is measured.
  static const Duration sampleEvery = Duration(milliseconds: 500);

  final OcrService _ocr;
  final ImagePicker? _picker;
  CameraController? _controller;
  bool _torchOn = false;
  bool _streaming = false;
  bool _measuring = false;
  DateTime _lastSample = DateTime.fromMillisecondsSinceEpoch(0);

  CameraController? get controller => _controller;
  bool get isOpen => _controller?.value.isInitialized ?? false;
  bool get torchOn => _torchOn;

  /// Opens the back camera. False when there is no camera or no permission.
  Future<bool> open() async {
    if (isOpen) return true;
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) return false;
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: Platform.isAndroid
            ? ImageFormatGroup.nv21
            : ImageFormatGroup.bgra8888,
      );
      await controller.initialize();
      _controller = controller;
      _torchOn = false;
      return true;
    } catch (e, stack) {
      AppLogger.error('Camera open failed', e, stack);
      return false;
    }
  }

  /// Samples preview frames and reports their measurements.
  Future<void> startGuidance(void Function(FrameStats stats) onStats) async {
    final c = _controller;
    if (c == null || _streaming) return;
    try {
      await c.startImageStream((image) {
        final now = DateTime.now();
        if (_measuring || now.difference(_lastSample) < sampleEvery) return;
        _lastSample = now;
        _measuring = true;
        _measure(image, c.description.sensorOrientation)
            .then((stats) {
              if (stats != null) onStats(stats);
            })
            .whenComplete(() => _measuring = false);
      });
      _streaming = true;
    } catch (e, stack) {
      AppLogger.error('Camera stream failed', e, stack);
    }
  }

  Future<void> stopGuidance() async {
    final c = _controller;
    if (c == null || !_streaming) return;
    _streaming = false;
    try {
      await c.stopImageStream();
    } catch (_) {}
  }

  Future<FrameStats?> _measure(CameraImage image, int sensorOrientation) async {
    try {
      final format = mlkit.InputImageFormatValue.fromRawValue(image.format.raw);
      if (format == null || image.planes.isEmpty) return null;
      final plane = image.planes.first;
      final brightness = averageLuma(
        plane.bytes,
        bgra: format == mlkit.InputImageFormat.bgra8888,
      );
      final input = mlkit.InputImage.fromBytes(
        bytes: plane.bytes,
        metadata: mlkit.InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation:
              mlkit.InputImageRotationValue.fromRawValue(sensorOrientation) ??
              mlkit.InputImageRotation.rotation0deg,
          format: format,
          bytesPerRow: plane.bytesPerRow,
        ),
      );
      // Text runs across the shorter side after rotation.
      final rotated = sensorOrientation == 90 || sensorOrientation == 270;
      return await _ocr.measureFrame(
        input,
        brightness: brightness,
        frameHeight: (rotated ? image.width : image.height).toDouble(),
      );
    } catch (e) {
      AppLogger.warn('Frame measure failed: $e');
      return null;
    }
  }

  /// Average brightness (0-255) of a sample of the frame. Android (NV21):
  /// every 16th byte of the Y plane, which is luma already. iPhone
  /// ([bgra], one 4-byte pixel per B,G,R,A): every 4th pixel, weighted as
  /// luma (0.299 R + 0.587 G + 0.114 B) so a blue-only reading does not
  /// call a warm, well-lit page dark.
  @visibleForTesting
  static double averageLuma(List<int> bytes, {bool bgra = false}) {
    if (bytes.isEmpty) return 0;
    var sum = 0.0;
    var count = 0;
    for (var i = 0; i < bytes.length; i += 16) {
      if (bgra) {
        if (i + 2 >= bytes.length) break;
        sum += 0.114 * bytes[i] + 0.587 * bytes[i + 1] + 0.299 * bytes[i + 2];
      } else {
        sum += bytes[i];
      }
      count++;
    }
    return count == 0 ? 0 : sum / count;
  }

  /// Takes a still photo and returns its temporary file path.
  Future<String?> capture() async {
    final c = _controller;
    if (c == null || !isOpen) return null;
    try {
      await stopGuidance();
      final file = await c.takePicture();
      return file.path;
    } catch (e, stack) {
      AppLogger.error('Capture failed', e, stack);
      return null;
    }
  }

  /// Turns the light on or off ("Bubuksan ko po ang ilaw").
  Future<bool> setTorch(bool on) async {
    final c = _controller;
    if (c == null || !isOpen) return false;
    try {
      await c.setFlashMode(on ? FlashMode.torch : FlashMode.off);
      _torchOn = on;
      return true;
    } catch (e) {
      AppLogger.warn('Torch unavailable: $e');
      return false;
    }
  }

  /// A text-message screenshot from the gallery. The returned path is the
  /// picker's own cache copy, which OCR deletes after reading.
  Future<String?> pickScreenshot() async {
    try {
      final file = await (_picker ?? ImagePicker()).pickImage(
        source: ImageSource.gallery,
        requestFullMetadata: false,
      );
      return file?.path;
    } catch (e, stack) {
      AppLogger.error('Gallery pick failed', e, stack);
      return null;
    }
  }

  Future<void> close() async {
    await stopGuidance();
    final c = _controller;
    _controller = null;
    _torchOn = false;
    if (c != null) {
      try {
        await c.dispose();
      } catch (_) {}
    }
  }
}
