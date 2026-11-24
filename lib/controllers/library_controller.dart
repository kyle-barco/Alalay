import 'package:flutter/foundation.dart';

import '../models/app_settings.dart';
import '../models/memory.dart';
import '../models/medicine.dart';
import '../models/validation_exception.dart';
import '../repositories/medicine_repository.dart';
import '../repositories/memory_repository.dart';
import '../services/feedback_service.dart';
import '../services/privacy/lock_service.dart';
import '../services/tts_service.dart';
import '../utils/reply_templates.dart';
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

  Map<MemoryCategory, List<Memory>> get groups => _groups;
  List<Medicine> get schedules => List.unmodifiable(_schedules);
  PendingChange? get pending => _pending;
  bool get loaded => _loaded;
  bool get isEmpty => _groups.isEmpty && _schedules.isEmpty;
  bool get locked => _settings.settings.needsLock && !_unlocked;
  bool get canUseFingerprint =>
      _fingerprintAvailable == true &&
      _settings.settings.lockMethod == LockMethod.fingerprint;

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
    _unlocked = false;
    _loaded = false;
    _groups = const {};
    _schedules = const [];
    _pending = null;
    safeNotify();
  }

  // ---- Edit and delete (confirm first) ----

  Future<void> requestDelete(Memory memory) async {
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
  }) async {
    final replacement = Memory(
      id: memory.id,
      category: memory.category,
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
