import 'dart:io';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    as mlkit;

import '../models/scanned_document.dart';
import '../utils/logger.dart';
import 'camera_guidance.dart';

/// On-device text recognition with ML Kit (Latin script: Filipino and
/// English). No image ever leaves the phone.
///
/// Concrete class; tests subclass it with a fake that returns fixed text.
class OcrService {
  OcrService();

  mlkit.TextRecognizer? _recognizer;

  mlkit.TextRecognizer get _engine => _recognizer ??= mlkit.TextRecognizer(
    script: mlkit.TextRecognitionScript.latin,
  );

  /// Reads a captured photo or a gallery screenshot, then deletes the file,
  /// including when recognition fails. The image is never stored.
  Future<ScannedDocument> readFile(
    String path, {
    required DateTime capturedAt,
    bool deleteAfter = true,
  }) async {
    try {
      final result = await _engine.processImage(
        mlkit.InputImage.fromFilePath(path),
      );
      return toDocument(result, capturedAt);
    } finally {
      if (deleteAfter) await deleteQuietly(path);
    }
  }

  /// Recognizes a live preview frame and measures it for spoken guidance.
  Future<FrameStats> measureFrame(
    mlkit.InputImage image, {
    required double brightness,
    required double frameHeight,
  }) async {
    final result = await _engine.processImage(image);
    final heights = <double>[
      for (final block in result.blocks)
        for (final line in block.lines)
          if (frameHeight > 0) line.boundingBox.height / frameHeight,
    ];
    return FrameStats(
      brightness: brightness,
      lineCount: heights.length,
      medianLineHeight: GuidanceRules.median(heights),
    );
  }

  /// Lines in reading order (ScannedDocument sorts them top to bottom).
  static ScannedDocument toDocument(
    mlkit.RecognizedText result,
    DateTime capturedAt,
  ) {
    return ScannedDocument(
      capturedAt: capturedAt,
      lines: [
        for (final block in result.blocks)
          for (final line in block.lines)
            TextLine(
              text: line.text,
              top: line.boundingBox.top,
              left: line.boundingBox.left,
              height: line.boundingBox.height,
            ),
      ],
    );
  }

  static Future<void> deleteQuietly(String path) async {
    try {
      final file = File(path);
      if (await file.exists()) await file.delete();
    } catch (e) {
      AppLogger.warn('Could not delete a temporary image (${e.runtimeType})');
    }
  }

  Future<void> dispose() async {
    final r = _recognizer;
    _recognizer = null;
    if (r != null) await r.close();
  }
}
