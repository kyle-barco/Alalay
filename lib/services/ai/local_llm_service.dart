import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../config/app_config.dart';
import '../../config/prompts.dart';
import '../../utils/logger.dart';
import 'ai_json_validator.dart';
import 'gemini_client.dart';

/// The on-device model engine behind [EdgeAiLocalLlmService]. Kept thin so
/// the checksum, timeout and reply checks are testable without the native
/// plugin.
abstract class LocalEngine {
  Future<bool> isInstalled();

  /// Downloads the model and returns the path of the file on disk.
  /// [onProgress] gets 0.0 to 1.0.
  Future<String?> install(
    String url,
    void Function(double progress) onProgress,
  );

  void cancelInstall();

  Future<void> uninstall();

  /// Runs the model on [turns] (oldest first, the senior's question last).
  Future<String> generate({
    required String system,
    required List<GeminiTurn> turns,
  });
}

/// A small language model that runs on the phone, so Lai can answer
/// everyday questions without internet (CH-10). Like [AiService], [reply]
/// returns null on any failure and the controller then keeps its old
/// "internet is needed" answer.
abstract class LocalLlmService {
  /// True when this build knows where to download the model from.
  bool get available;

  Future<bool> installed();

  /// Downloads and verifies the model. False on failure or a wrong checksum
  /// (the file is then deleted).
  Future<bool> download({void Function(double progress)? onProgress});

  void cancelDownload();

  Future<void> remove();

  Future<String?> reply(String question, {List<GeminiTurn> history = const []});
}

class EdgeAiLocalLlmService implements LocalLlmService {
  EdgeAiLocalLlmService(
    this._engine, {
    this.url = AppConfig.localModelUrl,
    this.sha256Hex = AppConfig.localModelSha256,
    this.expectedBytes = AppConfig.localModelBytes,
    this.timeout = AppConfig.localAiTimeout,
  });

  final LocalEngine _engine;
  final String url;
  final String sha256Hex;
  final int expectedBytes;
  final Duration timeout;

  /// Both are needed: no checksum means no download (FR-3).
  @override
  bool get available => url.isNotEmpty && sha256Hex.isNotEmpty;

  @override
  Future<bool> installed() async {
    if (!available) return false;
    try {
      return await _engine.isInstalled();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> download({void Function(double progress)? onProgress}) async {
    if (!available) return false;
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      AppLogger.warn('Offline model URL must use HTTPS.');
      return false;
    }
    try {
      final path = await _engine.install(url, (p) => onProgress?.call(p));
      if (path == null) return false;
      final file = File(path);
      if (expectedBytes > 0 && await file.length() != expectedBytes) {
        AppLogger.warn('Offline model size mismatch; file removed.');
        await remove();
        return false;
      }
      final digest = await sha256.bind(file.openRead()).first;
      if (digest.toString() != sha256Hex.toLowerCase()) {
        AppLogger.warn('Offline model checksum mismatch; file removed.');
        await remove();
        return false;
      }
      return true;
    } catch (e, stack) {
      AppLogger.error('Offline model download failed', e, stack);
      await remove();
      return false;
    }
  }

  @override
  void cancelDownload() => _engine.cancelInstall();

  @override
  Future<void> remove() async {
    try {
      await _engine.uninstall();
    } catch (e, stack) {
      AppLogger.error('Offline model not removed', e, stack);
    }
  }

  @override
  Future<String?> reply(
    String question, {
    List<GeminiTurn> history = const [],
  }) async {
    if (!await installed()) {
      AppLogger.warn('Offline model: not installed');
      return null;
    }
    // Never log the question or the answer: only timings, lengths, types.
    final sw = Stopwatch()..start();
    try {
      final raw = await _engine
          .generate(
            system: Prompts.everydayReplyInstruction,
            turns: [
              ...history,
              GeminiTurn(fromUser: true, text: question),
            ],
          )
          .timeout(timeout);
      final reply = AiJsonValidator.reply(raw);
      AppLogger.info(
        'Offline model ${reply == null ? 'answer dropped (empty, dose or no po)' : 'ok'} '
        'in ${sw.elapsedMilliseconds} ms, ${raw.length} chars',
      );
      return reply;
    } catch (e) {
      AppLogger.warn(
        'Offline model failed after ${sw.elapsedMilliseconds} ms (${e.runtimeType})',
      );
      return null;
    }
  }
}
