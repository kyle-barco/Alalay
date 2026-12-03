import '../../config/prompts.dart';
import '../../models/document_answer.dart';
import '../../models/parsed_intent.dart';
import 'gemini_client.dart';

/// Why the last AI call returned null, so the chat can say the real reason.
enum AiFailure {
  /// No network path to Gemini (airplane mode, no data, DNS or TLS failure).
  offline,
  timeout,

  /// No API key was compiled into this build.
  notConfigured,

  /// Gemini refused the key (invalid, or restricted in Google Cloud).
  rejected,

  /// Rate limit or the daily cap.
  limited,

  /// Server error, blocked prompt, or an answer that could not be used.
  failed;

  /// True when Gemini answered, so the phone itself has internet.
  bool get serverReached =>
      this == rejected || this == limited || this == failed;
}

/// Abstract AI service for intent extraction, document Q&A, and reply phrasing.
/// All methods return null on error, timeout, or quota limit to trigger offline fallback.
abstract class AiService {
  /// Whether the online AI can be reached now (header status only; the real
  /// request decides each turn).
  Future<bool> reachable();

  /// Why the last call returned null; null after a success.
  AiFailure? get lastFailure;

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
