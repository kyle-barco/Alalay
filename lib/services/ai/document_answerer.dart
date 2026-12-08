import '../../models/scanned_document.dart';
import '../nlp/document_rules.dart';
import '../nlp/safety_rules.dart';
import 'ai_service.dart';

/// What an answer about a read document says.
enum DocumentReplyKind {
  /// Urgent words: show the call buttons.
  urgent,

  /// A medicine question about a medicine label: its own words ([text]).
  labelWords,

  /// A medicine question about anything else: refuse (CC-05).
  medicalRefusal,

  /// A line quoted from the document ([text]) (BA-06).
  quote,

  /// Neither the rules nor the online AI found it in the document.
  notFound,
}

class DocumentReply {
  const DocumentReply(this.kind, [this.text]);

  final DocumentReplyKind kind;

  /// The quoted line or label words; null for the other kinds.
  final String? text;
}

/// Answers a question about a read document, for Basahin and for a photo
/// sent to Lai. Answers only ever quote the document: the offline rules
/// first, then the online AI, whose quote must be found in the text
/// (BA-06). Medicine labels are answered with their own words (BA-09).
class DocumentAnswerer {
  const DocumentAnswerer({
    required this._ai,
    required this._rules,
    required this._safety,
  });

  final AiService _ai;
  final DocumentRules _rules;
  final SafetyRules _safety;

  Future<DocumentReply> answer(
    ScannedDocument doc,
    String question, {
    required DateTime now,
  }) async {
    switch (_safety.check(question)) {
      case SafetyVerdict.urgent:
        return const DocumentReply(DocumentReplyKind.urgent);
      case SafetyVerdict.medical:
        return _rules.isMedicineLabel(doc)
            ? DocumentReply(DocumentReplyKind.labelWords, labelLines(doc))
            : const DocumentReply(DocumentReplyKind.medicalRefusal);
      case SafetyVerdict.none:
        break;
    }
    final offline = _rules.answerOffline(question, doc, now: now);
    if (offline != null) {
      return DocumentReply(DocumentReplyKind.quote, offline.quotedLine);
    }
    // The AI adapter hides names and obeys the online-AI switch.
    try {
      final answer = await _ai.answerDocumentQuestion(doc.fullText, question);
      final quoted = answer?.quotedLine?.trim();
      if (answer != null &&
          answer.found &&
          quoted != null &&
          _rules.quotesDocument(quoted, doc)) {
        return DocumentReply(DocumentReplyKind.quote, quoted);
      }
    } catch (_) {
      // Not found: the caller offers the whole text.
    }
    return const DocumentReply(DocumentReplyKind.notFound);
  }

  /// The label lines about taking the medicine, word for word, or the whole
  /// label when none stand out.
  static String labelLines(ScannedDocument doc) {
    final usage = RegExp(
      r'\b(take|inumin|dosage|dose|tablet|capsule|tableta|kapsula|mg|ml|'
      r'times|beses|daily|araw-araw|direction|paraan)\b',
      caseSensitive: false,
    );
    final picked = doc.lines.map((l) => l.text).where(usage.hasMatch).toList();
    return (picked.isEmpty ? doc.lines.map((l) => l.text) : picked).join('. ');
  }
}
