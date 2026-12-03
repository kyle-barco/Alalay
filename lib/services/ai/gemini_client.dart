import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../../config/app_config.dart';

/// One turn of a conversation sent to Gemini.
class GeminiTurn {
  const GeminiTurn({required this.fromUser, required this.text});

  /// True for what the senior said, false for what Lai answered.
  final bool fromUser;
  final String text;
}

/// Sends one generateContent request to Gemini and returns the reply text.
/// Throws on any network, HTTP or empty-answer failure; callers catch it.
abstract class GeminiClient {
  Future<String> generate({
    required String system,
    required List<GeminiTurn> turns,
    Map<String, Object?>? schema,
  });

  /// Whether the Gemini host can be reached right now (DNS check only).
  Future<bool> reachable();
}

/// A non-200 answer. Carries only the status and Google's fixed error code
/// (such as `API_KEY_INVALID`), never the body, which may echo the request.
class GeminiHttpException extends HttpException {
  GeminiHttpException(this.statusCode, this.reason)
    : super('Gemini HTTP $statusCode${reason == null ? '' : ' $reason'}');

  final int statusCode;
  final String? reason;
}

/// [GeminiClient] over the Gemini REST API with a developer API key.
///
/// The key travels in the `x-goog-api-key` header, never in the URL, so it
/// does not show up in logged URLs or exceptions.
class HttpGeminiClient implements GeminiClient {
  HttpGeminiClient(
    this._apiKey, {
    this.baseUrl = 'https://generativelanguage.googleapis.com',
    this.model = AppConfig.geminiModel,
    HttpClient? http,
  }) : _http =
           http ??
           (HttpClient()..connectionTimeout = AppConfig.aiConnectTimeout);

  final String _apiKey;
  final String baseUrl;
  final String model;
  final HttpClient _http;

  @override
  Future<String> generate({
    required String system,
    required List<GeminiTurn> turns,
    Map<String, Object?>? schema,
  }) async {
    final uri = Uri.parse('$baseUrl/v1beta/models/$model:generateContent');
    final body = jsonEncode(
      requestBody(system: system, turns: turns, schema: schema),
    );
    final req = await _http.postUrl(uri);
    req.headers
      ..contentType = ContentType.json
      ..set('x-goog-api-key', _apiKey);
    req.add(utf8.encode(body));
    final res = await req.close();
    final text = await res.transform(utf8.decoder).join();
    if (res.statusCode != HttpStatus.ok) {
      throw GeminiHttpException(res.statusCode, _errorReason(text));
    }
    return replyText(text);
  }

  /// Google's machine code for an error body (`error.details[].reason` or
  /// `error.status`). Only UPPER_SNAKE values pass, so free text is never kept.
  static String? _errorReason(String body) {
    try {
      final error = (jsonDecode(body) as Map)['error'];
      if (error is! Map) return null;
      final details = error['details'];
      final codes = [
        if (details is List)
          for (final d in details)
            if (d is Map) d['reason'],
        error['status'],
      ];
      for (final c in codes) {
        if (c is String && RegExp(r'^[A-Z_]+$').hasMatch(c)) return c;
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<bool> reachable() async {
    try {
      final host = Uri.parse(baseUrl).host;
      final found = await InternetAddress.lookup(host)
          .timeout(AppConfig.aiConnectTimeout);
      return found.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// The JSON request for generateContent.
  static Map<String, Object?> requestBody({
    required String system,
    required List<GeminiTurn> turns,
    Map<String, Object?>? schema,
  }) => {
    'systemInstruction': {
      'parts': [
        {'text': system},
      ],
    },
    'contents': [
      for (final t in turns)
        {
          'role': t.fromUser ? 'user' : 'model',
          'parts': [
            {'text': t.text},
          ],
        },
    ],
    'generationConfig': {
      'temperature': AppConfig.aiTemperature,
      if (schema != null) 'responseMimeType': 'application/json',
      'responseSchema': ?schema,
    },
  };

  /// The first candidate's text. Throws when the prompt was blocked or the
  /// answer is empty.
  static String replyText(String responseJson) {
    final decoded = jsonDecode(responseJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Gemini: not a JSON object');
    }
    final candidates = decoded['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const FormatException('Gemini: no candidates (blocked?)');
    }
    final content = (candidates.first as Map<String, dynamic>)['content'];
    final parts = content is Map<String, dynamic> ? content['parts'] : null;
    if (parts is! List) throw const FormatException('Gemini: no parts');
    final text = parts
        .whereType<Map<String, dynamic>>()
        .map((p) => p['text'])
        .whereType<String>()
        .join()
        .trim();
    if (text.isEmpty) throw const FormatException('Gemini: empty answer');
    return text;
  }
}
