import '../../config/prompts.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';

/// Abstract AI service for intent extraction, document Q&A, and reply phrasing.
/// All methods return null on error, timeout, or quota limit to trigger offline fallback.
abstract class AiService {
  Future<ParsedIntent?> extractIntent(IntentRequest req);

  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  );

  Future<String?> phraseEverydayReply(String question);
}
