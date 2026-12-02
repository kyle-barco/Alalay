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
    required SpeechService speech,
    required PermissionService permissions,
    required MemoryRepository memories,
    required this.tts,
    required this.feedback,
    Clock clock = const SystemClock(),
  }) : _speech = speech,
       _permissions = permissions,
       _memories = memories,
       _clock = clock;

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
      _error = StringsFil.voiceMissingHelp;
      await say(StringsFil.voiceMissingHelp, pattern: FeedbackPattern.error);
      return;
    }

    _listening = true;
    safeNotify();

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

  @override
  void dispose() {
    _disposed = true;
    _listening = false;
    unawaited(_speech.stop());
    super.dispose();
  }
}
