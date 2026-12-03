import 'gemini_client.dart';
import 'local_llm_service.dart';

/// Used when the build has no offline model URL or the plugin failed to
/// start: Lai keeps its "internet is needed" answer.
class NullLocalLlmService implements LocalLlmService {
  const NullLocalLlmService();

  @override
  bool get available => false;

  @override
  Future<bool> installed() async => false;

  @override
  Future<bool> download({void Function(double progress)? onProgress}) async =>
      false;

  @override
  void cancelDownload() {}

  @override
  Future<void> remove() async {}

  @override
  Future<String?> reply(
    String question, {
    List<GeminiTurn> history = const [],
  }) async => null;
}
