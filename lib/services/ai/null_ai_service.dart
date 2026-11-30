import '../../config/prompts.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import 'ai_service.dart';

/// No-op fallback implementation of [AiService] when Firebase is not configured,
/// disabled, or offline. Always returns null, cleanly directing controllers to
/// their offline rule-based paths.
class NullAiService implements AiService {
  const NullAiService();

  @override
  Future<ParsedIntent?> extractIntent(IntentRequest req) async => null;

  @override
  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  ) async => null;

  @override
  Future<String?> phraseEverydayReply(String question) async => null;
}
