import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/memory.dart';
import '../models/medicine.dart';
import '../models/validation_exception.dart';
import '../repositories/medicine_repository.dart';
import '../repositories/memory_repository.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/permission_service.dart';
import '../services/privacy/lock_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
import '../utils/strings_fil.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// A change waiting for the senior's "Oo" (Level 2b).
class PendingChange {
  const PendingChange.edit(this.original, Memory this.replacement)
    : isDelete = false;
  const PendingChange.delete(this.original)
    : replacement = null,
      isDelete = true;

  final Memory original;
  final Memory? replacement;
  final bool isDelete;
}

/// Memories saved on one day, under a "Ngayon" / "Kahapon" / "Nob 21" label.
class LibrarySection {
  const LibrarySection(this.label, this.memories);
  final String label;
  final List<Memory> memories;
}

/// The Library: saved memories grouped by category, newest first, plus the
/// medicine schedules. Edits and deletes happen only after "Oo".
///
/// On a shared phone the Library opens only after the fingerprint or PIN.
class LibraryController extends ChangeNotifier with SpokenReplyMixin {
  LibraryController({
    required this._memories,
    required this._medicines,
    required this._settings,
    required this._lock,
    required this._clock,
    required this._speech,
    required this._permissions,
    required this.tts,
    required this.feedback,
  });

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final MemoryRepository _memories;
  final MedicineRepository _medicines;
  final SettingsController _settings;
  final LockService _lock;
  final Clock _clock;
  final SpeechService _speech;
  final PermissionService _permissions;

  /// Category order on screen.
  static const List<MemoryCategory> categoryOrder = [
    MemoryCategory.itemLocation,
    MemoryCategory.homeCheck,
    MemoryCategory.medicineLog,
    MemoryCategory.conversationNote,
    MemoryCategory.personalInfo,
    MemoryCategory.document,
  ];

  Map<MemoryCategory, List<Memory>> _groups = const {};
  List<Medicine> _schedules = const [];
  PendingChange? _pending;
  bool _unlocked = false;
  bool _loaded = false;
  bool? _fingerprintAvailable;
  MemoryCategory? _filter;
  String _query = '';

  Map<MemoryCategory, List<Memory>> get groups => _groups;
  List<Medicine> get schedules => List.unmodifiable(_schedules);
  PendingChange? get pending => _pending;
  bool get loaded => _loaded;
  bool get isEmpty => _groups.isEmpty && _schedules.isEmpty;

  /// A lock is set up, so the header offers a manual "I-lock".
  bool get canRelock => _settings.settings.needsLock;
  bool get locked => _settings.settings.needsLock && !_unlocked;
  bool get canUseFingerprint =>
      _fingerprintAvailable == true &&
      _settings.settings.lockMethod == LockMethod.fingerprint;

  /// The category chip that is on, or null for "Lahat".
  MemoryCategory? get filter => _filter;
  String get query => _query;

  /// What the list shows: memories that match the chip and the search
  /// words, newest first, grouped by the day they were saved.
  List<LibrarySection> get sections {
    final now = _clock.now();
    final words = _query.trim().toLowerCase();
    final all =
        <Memory>[for (final list in _groups.values) ...list]
            .where((m) => _filter == null || m.category == _filter)
            .where((m) {
              if (words.isEmpty) return true;
              return [
                m.item,
                m.place,
                m.content,
              ].whereType<String>().any((t) => t.toLowerCase().contains(words));
            })
            .toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    final out = <LibrarySection>[];
    for (final m in all) {
      final label = StringsFil.dayLabel(m.createdAt, now);
      if (out.isNotEmpty && out.last.label == label) {
        out.last.memories.add(m);
      } else {
        out.add(LibrarySection(label, [m]));
      }
    }
    return out;
  }

  /// Medicine schedules, shown under "Lahat" and "Gamot" (and search hits).
  List<Medicine> get visibleSchedules {
    if (_filter != null && _filter != MemoryCategory.medicineLog) {
      return const [];
    }
    final words = _query.trim().toLowerCase();
    return [
      for (final m in _schedules)
        if (words.isEmpty || m.name.toLowerCase().contains(words)) m,
    ];
  }

  /// True when something is saved but the chip or search hides all of it.
  bool get nothingMatches =>
      !isEmpty && sections.isEmpty && visibleSchedules.isEmpty;

  void setFilter(MemoryCategory? category) {
    _filter = category;
    safeNotify();
  }

  void setQuery(String text) {
    _query = text;
    safeNotify();
  }

  /// The row title: what the memory is about ("Salamin").
  static String titleOf(Memory m) {
    final t = (m.item ?? m.content ?? '').trim();
    return t.isEmpty ? '' : t[0].toUpperCase() + t.substring(1);
  }

  /// The row subtitle: where or what, then when ("Nasa ref · 8:15 AM").
  static String detailOf(Memory m) {
    final body =
        (m.category == MemoryCategory.itemLocation ? m.place : m.content)
            ?.trim() ??
        '';
    final time = StringsFil.clockLabel(m.createdAt);
    return body.isEmpty ? time : '$body \u00B7 $time';
  }

  /// Mic button on the search field: what the senior says becomes the search.
  Future<void> voiceSearch() async {
    try {
      var mic = await _permissions.status(AppPermission.microphone);
      if (mic != PermissionState.granted) {
        mic = await _permissions.request(AppPermission.microphone);
      }
      if (mic != PermissionState.granted) {
        await say(
          ReplyTemplates.permissionDenied,
          pattern: FeedbackPattern.error,
        );
        return;
      }
      await stopSpeaking(); // the microphone must not hear Lai
      final result = await _speech.listenOnce(
        localeId: _settings.settings.language.speechLocale,
      );
      if (!result.hasText) {
        await say(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
        return;
      }
      setQuery(result.text.trim());
    } catch (_) {
      await say(ReplyTemplates.laiError, pattern: FeedbackPattern.error);
    }
  }

  String? get pendingQuestion {
    final p = _pending;
    if (p == null) return null;
    return p.isDelete
        ? ReplyTemplates.confirmDelete(p.original)
        : ReplyTemplates.confirmEdit(p.replacement!);
  }

  Future<void> load() async {
    if (locked) {
      _fingerprintAvailable ??= await _lock.canUseFingerprint();
      safeNotify();
      return;
    }
    _groups = await _memories.groupedByCategory();
    _schedules = await _medicines.listActive(acceptedOnly: true);
    _loaded = true;
    safeNotify();
  }

  // ---- Lock ----

  Future<bool> unlockWithFingerprint() async {
    final ok = await _lock.authenticate(ReplyTemplates.locked);
    return _afterUnlock(ok);
  }

  Future<bool> unlockWithPin(String pin) async =>
      _afterUnlock(await _lock.checkPin(pin));

  Future<bool> _afterUnlock(bool ok) async {
    if (!ok) {
      await say(ReplyTemplates.unlockFailed, pattern: FeedbackPattern.error);
      return false;
    }
    _unlocked = true;
    await load();
    return true;
  }

  /// Locks again when the senior leaves the Library or the app.
  void relock() {
    if (!_settings.settings.needsLock || !_unlocked) return;
    _query = '';
    _filter = null;
    _unlocked = false;
    _loaded = false;
    _groups = const {};
    _schedules = const [];
    _pending = null;
    safeNotify();
  }

  // ---- Edit and delete (confirm first) ----

  Future<void> requestDelete(Memory memory) async {
    if (locked) {
      await say(ReplyTemplates.locked, pattern: FeedbackPattern.error);
      return;
    }
    _pending = PendingChange.delete(memory);
    safeNotify();
    await say(pendingQuestion!, pattern: FeedbackPattern.confirm);
  }

  /// Proposes an edit. Returns false (and says why) when a required field
  /// is empty.
  Future<bool> requestEdit(
    Memory memory, {
    String? item,
    String? place,
    String? content,
    MemoryCategory? category,
  }) async {
    if (locked) {
      await say(ReplyTemplates.locked, pattern: FeedbackPattern.error);
      return false;
    }
    final replacement = Memory(
      id: memory.id,
      category: category ?? memory.category,
      item: item ?? memory.item,
      place: place ?? memory.place,
      content: content ?? memory.content,
      eventDate: memory.eventDate,
      createdAt: memory.createdAt,
      source: memory.source,
      active: memory.active,
    );
    try {
      replacement.validate();
    } on ValidationException {
      await say(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
      return false;
    }
    _pending = PendingChange.edit(memory, replacement);
    safeNotify();
    await say(pendingQuestion!, pattern: FeedbackPattern.confirm);
    return true;
  }

  /// "Oo": apply the pending change.
  Future<void> confirm() async {
    if (locked) return;
    final p = _pending;
    if (p == null) return;
    _pending = null;
    if (p.isDelete) {
      await _memories.delete(p.original.id!);
      await load();
      await say(ReplyTemplates.deleted, pattern: FeedbackPattern.success);
    } else {
      await _memories.update(p.replacement!);
      await load();
      await say(ReplyTemplates.edited, pattern: FeedbackPattern.success);
    }
  }

  /// "Hindi": nothing changes.
  Future<void> cancel() async {
    if (_pending == null) return;
    _pending = null;
    safeNotify();
    await say(ReplyTemplates.unchanged);
  }
}
