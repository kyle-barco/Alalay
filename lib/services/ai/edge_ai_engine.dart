import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

import '../../utils/logger.dart';
import 'gemini_client.dart';
import 'local_llm_service.dart';

/// [LocalEngine] over flutter_edge_ai with the LiteRT-LM engine (Gemma
/// `.litertlm` files). Only one model is ever installed.
class EdgeAiEngine implements LocalEngine {
  /// Call once at startup, before any other method.
  static Future<void> init() =>
      FlutterEdgeAi.initialize(inferenceEngines: const [LiteRtLmEngine()]);

  CancelToken? _cancel;

  @override
  Future<bool> isInstalled() async =>
      (await FlutterEdgeAi.listInstalledModels()).isNotEmpty;

  @override
  Future<String?> install(
    String url,
    void Function(double progress) onProgress,
  ) async {
    final cancel = _cancel = CancelToken();
    final installation =
        await FlutterEdgeAi.installModel(
              // Picks the chat template; thinking stays off. shortcut: fixed
              // to Qwen3.5, the LOCAL_MODEL_URL file (Qwen3.5 0.8B, chosen to
              // fit low-end phones); make it configurable if that URL ever
              // points at another model family.
              modelType: ModelType.qwen35,
              fileType: ModelFileType.litertlm,
            )
            .fromNetwork(url)
            .withProgress((percent) => onProgress(percent / 100))
            .withCancelToken(cancel)
            .install();
    final paths = await FlutterEdgeAiPlugin.instance.modelManager
        .getModelFilePaths(installation.spec);
    return paths?.values.firstOrNull;
  }

  @override
  void cancelInstall() => _cancel?.cancel();

  @override
  Future<void> uninstall() async {
    for (final id in await FlutterEdgeAi.listInstalledModels()) {
      await FlutterEdgeAi.uninstallModel(id);
    }
  }

  @override
  Future<String> generate({
    required String system,
    required List<GeminiTurn> turns,
  }) async {
    final sw = Stopwatch()..start();
    // GPU: on a Galaxy A12 (8x Cortex-A55) the CPU path took 43-104 s per
    // answer for 0.8B-1.7B models; the Mali GPU was the faster one.
    final model = await FlutterEdgeAi.getActiveModel(
      maxTokens: 1024,
      preferredBackend: PreferredBackend.gpu,
    );
    final chat = await model.openChat(
      systemInstruction: system,
      temperature: 0.3,
      // Lai keeps at most three short sentences (AiJsonValidator.reply), so
      // a longer answer only costs time on a slow phone.
      maxOutputTokens: 160,
    );
    try {
      for (final t in turns) {
        await chat.addQueryChunk(
          Message.text(text: t.text, isUser: t.fromUser),
        );
      }
      final out = StringBuffer();
      await for (final r in chat.generateChatResponseAsync()) {
        if (r is TextResponse) out.write(r.token);
      }
      // Real engine time, even when the caller's timeout already fired.
      AppLogger.info(
        'Offline engine done in ${sw.elapsedMilliseconds} ms, ${out.length} chars',
      );
      return out.toString();
    } finally {
      await chat.close();
    }
  }
}
