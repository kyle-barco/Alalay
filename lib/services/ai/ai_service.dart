import '../../config/prompts.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import 'gemini_client.dart';

/// Abstract AI service for intent extraction, document Q&A, and reply phrasing.
/// All methods return null on error, timeout, or quota limit to trigger offline fallback.
abstract class AiService {
  /// Whether the online AI can be reached now. False means use offline rules.
  Future<bool> reachable();

  Future<ParsedIntent?> extractIntent(IntentRequest req);

  Future<AiDocumentAnswer?> answerDocumentQuestion(
    String ocrText,
    String question,
  );

  /// A short Filipino answer to an everyday question; [history] is the
  /// chat so far (oldest first), so follow-up questions keep their context.
  Future<String?> phraseEverydayReply(
    String question, {
    List<GeminiTurn> history = const [],
  });
}
