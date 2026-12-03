import 'package:flutter_edge_ai/flutter_edge_ai.dart';
import 'package:flutter_edge_ai_litertlm/flutter_edge_ai_litertlm.dart';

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
              modelType: ModelType.gemmaIt,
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
    final model = await FlutterEdgeAi.getActiveModel(maxTokens: 1024);
    final chat = await model.openChat(
      systemInstruction: system,
      temperature: 0.3,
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
      return out.toString();
    } finally {
      await chat.close();
    }
  }
}
