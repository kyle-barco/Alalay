import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/memory.dart';
import '../models/validation_exception.dart';
import '../repositories/memory_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import '../utils/strings_fil.dart';
import 'spoken_reply_mixin.dart';

/// Controller for Pakinggan (CH-13): continuous speech-to-text captioning
/// with large, accessible text and one-tap saving as a conversation note.
class PakingganController extends ChangeNotifier with SpokenReplyMixin {
  PakingganController({
    required this._speech,
    required this._permissions,
    required this._memories,
    required this.tts,
    required this.feedback,
    this._clock = const SystemClock(),
  });

  final SpeechService _speech;
  final PermissionService _permissions;
  final MemoryRepository _memories;
  final Clock _clock;

  @override
  final TtsService tts;

  @override
  final FeedbackService feedback;

  final List<String> _segments = [];
  String _partial = '';
  bool _listening = false;
  bool _saved = false;
  bool _disposed = false;
  String? _error;

  bool get listening => _listening;
  bool get saved => _saved;
  String? get error => _error;
  String get partial => _partial;

  /// Full transcribed conversation so far, combining finalized segments and
  /// any in-progress partial speech.
  String get transcript {
    final parts = <String>[
      ..._segments,
      if (_partial.trim().isNotEmpty) _partial.trim(),
    ];
    return parts.join('\n');
  }

  bool get hasTranscript => transcript.trim().isNotEmpty;

  /// Starts continuous listening for the other person's speech.
  Future<void> startListening() async {
    if (_listening || _disposed) return;
    _error = null;
    _saved = false;

    final state = await _permissions.request(AppPermission.microphone);
    if (state != PermissionState.granted) {
      _error = ReplyTemplates.permissionDenied;
      await say(
        ReplyTemplates.permissionDenied,
        pattern: FeedbackPattern.error,
      );
      return;
    }

    _listening = true;
    safeNotify();
    await stopSpeaking(); // the microphone must not hear Lai

    while (_listening && !_disposed) {
      final result = await _speech.listenOnce(
        localeId: 'fil-PH',
        onPartial: (text) {
          if (!_listening || _disposed) return;
          _partial = text;
          safeNotify();
        },
      );

      if (!_listening || _disposed) break;

      if (result.hasText) {
        _segments.add(result.text.trim());
        _partial = '';
        safeNotify();
      } else if (result.languageUnavailable) {
        _error = StringsFil.voiceMissingHelp;
        _listening = false;
        safeNotify();
        break;
      } else if (result.errorCode == 'not_available') {
        _error = ReplyTemplates.laiError;
        _listening = false;
        safeNotify();
        break;
      } else {
        // Silence or noMatch: clear partial, yield briefly, and continue.
        _partial = '';
        safeNotify();
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
    }
  }

  /// Pauses continuous listening.
  Future<void> pauseListening() async {
    if (!_listening) return;
    _listening = false;
    _partial = '';
    safeNotify();
    await _speech.stop();
  }

  /// Clears the current transcript.
  void clear() {
    _segments.clear();
    _partial = '';
    _saved = false;
    _error = null;
    safeNotify();
  }

  /// "I-save ito": stores the transcribed conversation as a conversation note.
  Future<bool> saveNote() async {
    final text = transcript.trim();
    if (text.isEmpty) {
      await say(StringsFil.pakingganNothingToSave);
      return false;
    }

    final memory = Memory(
      category: MemoryCategory.conversationNote,
      item: deriveTopicLabel(text),
      content: text,
      createdAt: _clock.now(),
      source: MemorySource.lai,
    );

    try {
      await _memories.save(memory);
      _saved = true;
      safeNotify();
      await say(StringsFil.pakingganSaved, pattern: FeedbackPattern.success);
      return true;
    } on ValidationException catch (_) {
      _error = StringsFil.pakingganDoseBlocked;
      await say(
        StringsFil.pakingganDoseBlocked,
        pattern: FeedbackPattern.error,
      );
      return false;
    } catch (_) {
      await say(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
      return false;
    }
  }

  /// Derives a concise topic or speaker label from [transcript] so Sanayin
  /// can ask "Ano po ang naitala ninyo tungkol sa `<item>`?" (CH-13, SA-03).
  static String deriveTopicLabel(String transcript) {
    const fillers = {
      'po',
      'opo',
      'ang',
      'ng',
      'nang',
      'sa',
      'yung',
      'iyong',
      'ung',
      'ay',
      'at',
      'mga',
      'ko',
      'mo',
      'si',
      'ni',
      'kay',
      'sabi',
      'daw',
      'raw',
      'nga',
      'ba',
      'naman',
      'the',
      'a',
      'an',
      'is',
      'to',
    };
    final firstLine = transcript
        .split('\n')
        .map((l) => l.trim())
        .firstWhere((l) => l.isNotEmpty, orElse: () => '');
    final words = firstLine
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]', unicode: true), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !fillers.contains(w.toLowerCase()))
        .take(4)
        .toList();
    if (words.isEmpty) return 'usapan';
    final label = words.join(' ');
    return label.length <= 40 ? label : label.substring(0, 40).trimRight();
  }

  @override
  void dispose() {
    _disposed = true;
    _listening = false;
    unawaited(_speech.stop());
    super.dispose();
  }
}
