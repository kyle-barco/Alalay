import 'dart:convert';

import '../../models/document_answer.dart';
import '../../models/memory.dart';
import '../../models/parsed_intent.dart';
import '../../models/validation_exception.dart';

/// Validates raw JSON output from Gemini models and builds strongly typed models.
/// Throws FormatException or ValidationException on invalid or unsafe outputs.
abstract final class AiJsonValidator {
  /// Strips markdown fences (e.g. ```json ... ```) from model output.
  static String cleanJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('```json')) {
      text = text.substring(7);
    } else if (text.startsWith('```')) {
      text = text.substring(3);
    }
    if (text.endsWith('```')) {
      text = text.substring(0, text.length - 3);
    }
    return text.trim();
  }

  /// Checks a Call 3 everyday reply before it is spoken: null when it is
  /// empty, has no "po" or names a dose; otherwise at most three sentences,
  /// with markdown marks removed because it is read aloud.
  static String? reply(String? raw) {
    final text = (raw ?? '')
        .replaceAll(RegExp(r'[*_#`]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (text.isEmpty || dosePattern.hasMatch(text)) return null;
    if (!RegExp(r'\b(po|opo)\b', caseSensitive: false).hasMatch(text)) {
      return null;
    }
    final sentences = RegExp(r'[^.!?]+[.!?]*').allMatches(text).toList();
    if (sentences.length <= 3) return text;
    return sentences.take(3).map((m) => m.group(0)!.trim()).join(' ');
  }

  /// Parses and validates Call 1 (intent extraction).
  static ParsedIntent intent(String? rawJson, {required DateTime now}) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      throw const FormatException('Empty JSON response from AI');
    }
    final cleaned = cleanJson(rawJson);
    final dynamic decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected JSON object for intent');
    }

    final intentWire = decoded['intent'] as String?;
    final intentType = IntentType.tryParse(intentWire);
    if (intentType == null) {
      throw FormatException('Invalid or missing intent: $intentWire');
    }

    final item = (decoded['item'] as String?)?.trim();
    final place = (decoded['place'] as String?)?.trim();
    final datetimeStr = (decoded['datetime'] as String?)?.trim();
    final medicineName = (decoded['medicineName'] as String?)?.trim();
    final originalText = (decoded['originalText'] as String?)?.trim() ?? '';
    final categoryWire = decoded['category'] as String?;
    MemoryCategory? category;
    if (categoryWire != null) {
      for (final c in MemoryCategory.values) {
        if (c.dbValue == categoryWire) {
          category = c;
          break;
        }
      }
    }

    // Dose pattern check: never allow doses in any entity field.
    if ((item != null && dosePattern.hasMatch(item)) ||
        (medicineName != null && dosePattern.hasMatch(medicineName)) ||
        (place != null && dosePattern.hasMatch(place))) {
      throw const ValidationException('dose', 'Dose in AI entity');
    }

    DateTime? parsedDatetime;
    if (datetimeStr != null && datetimeStr.isNotEmpty) {
      parsedDatetime = DateTime.tryParse(datetimeStr)?.toLocal();
      if (parsedDatetime == null) {
        throw FormatException('Invalid datetime format: $datetimeStr');
      }
    }

    switch (intentType) {
      case IntentType.saveItemLocation:
        if (item == null || item.isEmpty || place == null || place.isEmpty) {
          throw const FormatException(
            'save_item_location requires item and place',
          );
        }
        return ParsedIntent(
          intent: IntentType.saveItemLocation,
          originalText: originalText,
          path: IntentPath.ai,
          category: MemoryCategory.itemLocation,
          item: item,
          place: place,
        );

      case IntentType.saveHomeCheck:
        final target = item ?? place ?? originalText;
        if (target.isEmpty) {
          throw const FormatException('save_home_check requires item or place');
        }
        return ParsedIntent(
          intent: IntentType.saveHomeCheck,
          originalText: originalText,
          path: IntentPath.ai,
          category: MemoryCategory.homeCheck,
          item: target,
          place: place ?? 'naka-check',
        );

      case IntentType.logMedicine:
        final med = medicineName ?? item;
        if (med == null || med.isEmpty) {
          throw const FormatException('log_medicine requires medicine name');
        }
        return ParsedIntent(
          intent: IntentType.logMedicine,
          originalText: originalText,
          path: IntentPath.ai,
          category: MemoryCategory.medicineLog,
          medicineName: med,
          item: med,
        );

      case IntentType.saveConversationNote:
        final content = originalText.isNotEmpty ? originalText : (item ?? '');
        if (content.isEmpty) {
          throw const FormatException(
            'save_conversation_note requires content',
          );
        }
        return ParsedIntent(
          intent: IntentType.saveConversationNote,
          originalText: originalText,
          path: IntentPath.ai,
          category: MemoryCategory.conversationNote,
          item: content,
          content: content,
        );

      case IntentType.savePersonalInfo:
        final content = originalText.isNotEmpty ? originalText : (item ?? '');
        if (content.isEmpty) {
          throw const FormatException('save_personal_info requires content');
        }
        return ParsedIntent(
          intent: IntentType.savePersonalInfo,
          originalText: originalText,
          path: IntentPath.ai,
          category: MemoryCategory.personalInfo,
          item: content,
          content: content,
        );

      case IntentType.recall:
        if (item == null || item.isEmpty) {
          throw const FormatException('recall requires item');
        }
        return ParsedIntent(
          intent: IntentType.recall,
          originalText: originalText,
          path: IntentPath.ai,
          item: item,
        );

      case IntentType.setReminder:
        if (parsedDatetime == null) {
          throw const FormatException('set_reminder requires valid datetime');
        }
        if (parsedDatetime.isBefore(now)) {
          throw const FormatException(
            'set_reminder datetime cannot be in the past',
          );
        }
        final title = item ?? originalText;
        if (title.isEmpty) {
          throw const FormatException('set_reminder requires title/item');
        }
        return ParsedIntent(
          intent: IntentType.setReminder,
          originalText: originalText,
          path: IntentPath.ai,
          item: title,
          content: title,
          dateTime: parsedDatetime,
        );

      case IntentType.edit:
        if (item == null || item.isEmpty) {
          throw const FormatException('edit requires item');
        }
        return ParsedIntent(
          intent: IntentType.edit,
          originalText: originalText,
          path: IntentPath.ai,
          item: item,
          place: place,
        );

      case IntentType.delete:
        if (item == null || item.isEmpty) {
          throw const FormatException('delete requires item');
        }
        return ParsedIntent(
          intent: IntentType.delete,
          originalText: originalText,
          path: IntentPath.ai,
          item: item,
        );

      case IntentType.openScreen:
      case IntentType.everydayQuestion:
      case IntentType.medicalAdvice:
      case IntentType.urgent:
      case IntentType.unknown:
        return ParsedIntent(
          intent: intentType,
          originalText: originalText,
          path: IntentPath.ai,
          category: category,
          item: item,
          place: place,
          dateTime: parsedDatetime,
          medicineName: medicineName,
        );
    }
  }

  /// Parses and validates Call 2 (document Q&A).
  static AiDocumentAnswer document(String? rawJson) {
    if (rawJson == null || rawJson.trim().isEmpty) {
      throw const FormatException('Empty JSON response for document Q&A');
    }
    final cleaned = cleanJson(rawJson);
    final dynamic decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Expected JSON object for document Q&A');
    }

    final found = decoded['found'] == true;
    final answer = (decoded['answer'] as String?)?.trim();
    final quotedLine = (decoded['quotedLine'] as String?)?.trim();
    final rawDates = decoded['dates'];
    final dates = <String>[];
    if (rawDates is List) {
      for (final d in rawDates) {
        if (d is String && d.trim().isNotEmpty) {
          dates.add(d.trim());
        }
      }
    }

    if (found && (quotedLine == null || quotedLine.isEmpty)) {
      throw const FormatException(
        'Document Q&A found=true but quotedLine is missing',
      );
    }

    return AiDocumentAnswer(
      found: found,
      answer: answer,
      quotedLine: quotedLine,
      dates: dates,
    );
  }
}
