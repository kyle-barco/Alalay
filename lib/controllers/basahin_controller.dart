import 'dart:async';

import 'package:camera/camera.dart' show CameraController;
import 'package:flutter/foundation.dart';

import '../models/basahin_start.dart';
import '../models/detected_date.dart';
import '../models/memory.dart';
import '../models/reminder.dart';
import '../models/scanned_document.dart';
import '../models/validation_exception.dart';
import '../repositories/family_repository.dart';
import '../repositories/memory_repository.dart';
import '../repositories/reminder_repository.dart';
import '../services/ai/ai_service.dart';
import '../services/ai/document_answerer.dart';
import '../services/ai/null_ai_service.dart';
import '../services/call_service.dart';
import '../services/camera_guidance.dart';
import '../services/camera_service.dart';
import '../services/clock.dart';
import '../services/feedback_service.dart';
import '../services/nlp/document_rules.dart';
import '../services/nlp/safety_rules.dart';
import '../services/nlp/scam_detector.dart';
import '../services/nlp/tts_caption_mapper.dart';
import '../services/ocr_service.dart';
import '../services/permission_service.dart';
import '../services/speech_service.dart';
import '../services/tts_service.dart';
import '../utils/logger.dart';
import '../utils/reply_templates.dart';
import '../utils/strings_fil.dart';
import 'paalala_controller.dart';
import 'settings_controller.dart';
import 'spoken_reply_mixin.dart';

/// Where Basahin is in its flow.
enum BasahinPhase {
  /// Camera preview with spoken guidance.
  aiming,

  /// Taking the photo and recognizing text.
  recognizing,

  /// Text is on screen (being read aloud, or finished).
  showing,
}

/// Basahin: aim, capture (or pick a screenshot), read aloud with large
/// captions and word highlighting, answer simple questions, offer
/// reminders for future dates, and save a short summary.
///
/// Everything here works offline; online answers from Gemini are added in
/// Sprint 2 behind the same [ask] method.
class BasahinController extends ChangeNotifier with SpokenReplyMixin {
  BasahinController({
    required this._camera,
    required this._ocr,
    required this._rules,
    required this._safety,
    required this._memories,
    required this._reminders,
    required this._family,
    required this._settings,
    required this._paalala,
    required this._permissions,
    required this._speech,
    required this._calls,
    required this.tts,
    required this.feedback,
    required this._clock,
    this.ai = const NullAiService(),
    this._guidance = const GuidanceRules(),
    this._scamDetector = const ScamDetector(),
    this._captionMapper = const TtsCaptionMapper(),
  });

  @override
  final TtsService tts;
  @override
  final FeedbackService feedback;
  final AiService ai;
  final CameraService _camera;
  final OcrService _ocr;
  final DocumentRules _rules;
  final SafetyRules _safety;
  final MemoryRepository _memories;
  final ReminderRepository _reminders;
  final FamilyRepository _family;
  final SettingsController _settings;
  final PaalalaController _paalala;
  final PermissionService _permissions;
  final SpeechService _speech;
  final CallService _calls;
  final Clock _clock;
  final GuidanceRules _guidance;
  final ScamDetector _scamDetector;
  final TtsCaptionMapper _captionMapper;

  /// Minimum time between two spoken camera hints.
  static const Duration hintGap = Duration(seconds: 4);

  BasahinPhase _phase = BasahinPhase.aiming;
  bool _cameraReady = false;
  bool _cameraFailed = false;
  CameraHint? _hint;
  DateTime? _lastHintAt;
  ScannedDocument? _document;
  bool _isMedicineLabel = false;
  bool _reading = false;
  bool _stopRequested = false;
  int? _readingLine;
  int? _wordStart;
  int? _wordEnd;
  final List<DetectedDate> _dateOffers = [];
  Memory? _lastSaved;
  Memory? _pendingSave;
  bool _listening = false;
  String _heard = '';
  bool _urgent = false;
  String? _familyPhone;
  ScamCheckResult _scamResult = const ScamCheckResult.safe();
  StreamSubscription<TtsProgress>? _progressSub;
  bool _active = false;

  BasahinPhase get phase => _phase;

  /// The camera view shows its own spoken hint over the preview.
  @override
  bool get captionInline => _phase != BasahinPhase.showing;

  /// What Basahin says is mostly the document itself (its lines, amounts,
  /// answers), so none of it is kept in Lai's chat as an Abiso notice:
  /// document text is never stored or sent as chat context (NF-09).
  @override
  bool get captionLogged => false;

  bool get cameraReady => _cameraReady;
  bool get cameraFailed => _cameraFailed;
  CameraController? get cameraController => _camera.controller;
  bool get torchOn => _camera.torchOn;
  CameraHint? get hint => _hint;
  ScannedDocument? get document => _document;
  List<String> get lines =>
      _document?.lines.map((l) => l.text).toList() ?? const [];
  List<DetectedDate> get extractedDates =>
      _document?.extractedDates ?? const [];
  List<CandidatePhoneNumber> get candidatePhoneNumbers =>
      _document?.candidatePhoneNumbers ?? const [];
  List<CandidateAmount> get candidateAmounts =>
      _document?.candidateAmounts ?? const [];
  List<CandidateLocation> get candidateLocations =>
      _document?.candidateLocations ?? const [];
  bool get hasExtractedInfo =>
      extractedDates.isNotEmpty ||
      candidatePhoneNumbers.isNotEmpty ||
      candidateAmounts.isNotEmpty ||
      candidateLocations.isNotEmpty;
  bool get isMedicineLabel => _isMedicineLabel;
  bool get reading => _reading;
  int? get readingLine => _readingLine;
  int? get wordStart => _wordStart;
  int? get wordEnd => _wordEnd;
  DetectedDate? get dateOffer => _dateOffers.isEmpty ? null : _dateOffers.first;
  Memory? get lastSaved => _lastSaved;
  Memory? get pendingSave => _pendingSave;

  /// When the photo was read ("Na-scan ngayon, 9:40 AM" in the header).
  DateTime? get capturedAt => _document?.capturedAt;

  /// The document's own heading ("Bill sa kuryente"): its first line,
  /// tidied; a fixed name for a medicine label.
  String get documentTitle {
    if (_isMedicineLabel) return StringsFil.medicineLabelTitle;
    final doc = _document;
    final first = doc == null || doc.isEmpty ? '' : doc.lines.first.text.trim();
    if (first.isEmpty) return StringsFil.basahinTitle;
    final lower = first.toLowerCase();
    final tidy = lower[0].toUpperCase() + lower.substring(1);
    return tidy.length > 28 ? '${tidy.substring(0, 27)}\u2026' : tidy;
  }

  /// A+ and A-: one step of the app-wide text size.
  static const double textStep = 0.2;
  Future<void> biggerText() =>
      _settings.setTextSize(_settings.settings.textSize + textStep);
  Future<void> smallerText() =>
      _settings.setTextSize(_settings.settings.textSize - textStep);

  bool get listening => _listening;
  String get heard => _heard;
  bool get urgent => _urgent;
  bool get hasFamilyPhone => (_familyPhone ?? '').isNotEmpty;

  // ---- Camera ----

  /// Opens the camera and starts spoken guidance; for Lai's + button, the
  /// camera or the gallery hands the text back instead ([entry]); a
  /// document Lai already read is shown at once.
  Future<void> start({BasahinStart entry = const BasahinStart.camera()}) async {
    if (_active) return;
    _active = true;
    _entry = entry;
    _handoff = null;
    _handedOff = false;
    _document = null;
    _dateOffers.clear();
    _lastSaved = null;
    _pendingSave = null;
    _urgent = false;
    _hint = null;
    _lastHintAt = null;
    _heard = '';
    _progressSub ??= tts.progress.listen(_onProgress);
    _familyPhone = (await _family.load()).familyPhone;
    // A photo handed to Lai last time left the phase at "recognizing".
    _phase = BasahinPhase.aiming;
    switch (entry.mode) {
      case BasahinStartMode.show:
        await showDocument(entry.document!);
      case BasahinStartMode.laiGallery:
        await pickFromGallery();
      case BasahinStartMode.camera:
      case BasahinStartMode.laiCamera:
        await _openCamera();
        await say(ReplyTemplates.basahinIntro);
    }
  }

  // ---- Lai's + button ----

  BasahinStart _entry = const BasahinStart.camera();
  ScannedDocument? _handoff;
  bool _handedOff = false;

  /// For Lai: the photo was read (or the picker closed); the screen closes
  /// and gives [takeHandoff] back to the chat.
  bool get handedOff => _handedOff;

  /// The document read for Lai, once; null if nothing was read.
  ScannedDocument? takeHandoff() {
    final doc = _handoff;
    _handoff = null;
    return doc;
  }

  void _handOff(ScannedDocument? doc) {
    _handoff = doc;
    _handedOff = true;
    safeNotify();
  }

  Future<void> _openCamera() async {
    var state = await _permissions.status(AppPermission.camera);
    if (state != PermissionState.granted) {
      state = await _permissions.request(AppPermission.camera);
    }
    final ok = state == PermissionState.granted && await _camera.open();
    _cameraReady = ok;
    _cameraFailed = !ok;
    _phase = BasahinPhase.aiming;
    safeNotify();
    if (ok) {
      await _camera.startGuidance(onFrame);
    } else {
      await say(
        ReplyTemplates.cameraUnavailable,
        pattern: FeedbackPattern.error,
      );
    }
  }

  /// One measured preview frame. Speaks a hint when it changes, at most
  /// once every [hintGap]; turns the light on when it is too dark.
  Future<void> onFrame(FrameStats stats) async {
    if (_phase != BasahinPhase.aiming) return;
    final hint = _guidance.evaluate(stats);
    final now = _clock.now();
    final changed = hint != _hint;
    _hint = hint;
    safeNotify();
    if (!changed) return;
    if (_lastHintAt != null && now.difference(_lastHintAt!) < hintGap) return;
    _lastHintAt = now;
    switch (hint) {
      case CameraHint.tooDark:
        if (!_camera.torchOn) await _camera.setTorch(true);
        await say(ReplyTemplates.hintTooDark);
      case CameraHint.tooFar:
        await say(ReplyTemplates.hintTooFar);
      case CameraHint.noText:
        await say(ReplyTemplates.hintNoText);
      case CameraHint.ready:
        await say(ReplyTemplates.hintReady, pattern: FeedbackPattern.success);
    }
  }

  Future<void> toggleTorch() async {
    await _camera.setTorch(!_camera.torchOn);
    safeNotify();
  }

  // ---- Capture and read ----

  /// "Basahin": take the photo, recognize it on the phone, delete the
  /// image, and read the text aloud.
  Future<void> capture() async {
    if (_phase == BasahinPhase.recognizing) return;
    _phase = BasahinPhase.recognizing;
    safeNotify();
    unawaited(say(ReplyTemplates.reading));
    final path = await _camera.capture();
    await _recognize(path);
  }

  /// A text-message screenshot from the gallery, read like a photo.
  Future<void> pickFromGallery() async {
    if (_phase == BasahinPhase.recognizing) return;
    await _camera.stopGuidance();
    final path = await _camera.pickScreenshot();
    if (path == null) {
      if (_entry.mode == BasahinStartMode.laiGallery) return _handOff(null);
      if (_cameraReady) await _camera.startGuidance(onFrame);
      return;
    }
    _phase = BasahinPhase.recognizing;
    safeNotify();
    await _recognize(path);
  }

  Future<void> _recognize(String? path) async {
    ScannedDocument? doc;
    if (path != null) {
      try {
        doc = await _ocr.readFile(path, capturedAt: _clock.now());
      } catch (e, stack) {
        AppLogger.error('OCR failed', e, stack);
      }
    }
    if (doc == null || doc.isEmpty) {
      _phase = BasahinPhase.aiming;
      safeNotify();
      await say(
        doc == null ? ReplyTemplates.ocrFailed : ReplyTemplates.noTextFound,
        pattern: FeedbackPattern.error,
      );
      // From the gallery there is no camera to try again with.
      if (_entry.mode == BasahinStartMode.laiGallery) return _handOff(null);
      if (_cameraReady) await _camera.startGuidance(onFrame);
      return;
    }
    // For Lai: the chat summarises it; nothing is read aloud here.
    if (_entry.forLai) return _handOff(doc);
    await showDocument(doc);
  }

  /// Shows a recognized document and reads it aloud, unless flagged as a
  /// potential scam (BA-11). Public so tests and the gallery path share it.
  Future<void> showDocument(ScannedDocument doc) async {
    final now = _clock.now();
    final normalized =
        doc.extractedDates.isNotEmpty ||
            doc.candidateAmounts.isNotEmpty ||
            doc.detectedType != DocumentType.unknown
        ? doc
        : _rules.normalize(doc, now: now);
    _document = normalized;
    _isMedicineLabel =
        normalized.detectedType == DocumentType.medicineLabel ||
        _rules.isMedicineLabel(normalized);
    _scamResult = _scamDetector.check(normalized);
    _lastSaved = null;
    _pendingSave = null;
    _dateOffers
      ..clear()
      ..addAll(normalized.extractedDates.where((d) => d.offersReminder(now)));
    _phase = BasahinPhase.showing;
    safeNotify();
    if (_scamResult.isScam) {
      await say(ReplyTemplates.scamWarning, pattern: FeedbackPattern.error);
      return;
    }
    await readAloud();
  }

  /// Scam check result for the current document (BA-11).
  ScamCheckResult get scamResult => _scamResult;

  /// Whether the current document was flagged as a potential scam (BA-11).
  bool get isScamFlagged => _scamResult.isScam;

  /// Clears the scam warning and reads the flagged document aloud anyway.
  Future<void> proceedReadingFlagged() async {
    _scamResult = const ScamCheckResult.safe();
    safeNotify();
    await readAloud();
  }

  /// Dismisses the scam warning and returns to the camera aiming phase.
  Future<void> dismissScamWarning() => scanAgain();

  /// Reads every line, highlighting the current line (and word, when the
  /// voice reports progress). Medicine labels start with "Ayon po sa
  /// nakasulat" and end with the doctor or pharmacist referral.
  Future<void> readAloud({bool slower = false}) async {
    final doc = _document;
    if (doc == null || _reading) return;
    _reading = true;
    _stopRequested = false;
    safeNotify();
    try {
      unawaited(feedback.vibrate(FeedbackPattern.reply));
      if (_isMedicineLabel) await say(ReplyTemplates.labelIntro);
      for (var i = 0; i < doc.lines.length; i++) {
        if (_stopRequested) break;
        _readingLine = i;
        _wordStart = null;
        _wordEnd = null;
        safeNotify();
        await tts.speak(doc.lines[i].text, slower: slower);
      }
    } finally {
      _reading = false;
      _readingLine = null;
      _wordStart = null;
      _wordEnd = null;
      safeNotify();
    }
    if (_stopRequested) return;
    if (_isMedicineLabel) await say(ReplyTemplates.labelReferral);
    if (dateOffer != null) {
      await say(
        ReplyTemplates.dateOffer(dateOffer!),
        pattern: FeedbackPattern.confirm,
      );
    } else {
      await say(ReplyTemplates.doneReading);
    }
  }

  void _onProgress(TtsProgress p) {
    final line = _readingLine;
    final doc = _document;
    if (line == null || doc == null || line >= doc.lines.length) return;
    final span = _captionMapper.mapProgress(
      lineText: doc.lines[line].text,
      spokenText: p.text,
      start: p.start,
      end: p.end,
    );
    _wordStart = span?.start;
    _wordEnd = span?.end;
    safeNotify();
  }

  /// "Ulitin" reads the document again.
  Future<void> ulitin() => readAloud();

  /// "Mas mabagal" reads it again, slower.
  Future<void> masMabagal() => readAloud(slower: true);

  /// "Tigil" stops reading at once.
  Future<void> tigil() async {
    _stopRequested = true;
    await stopSpeaking();
  }

  /// "Kumuha ulit": back to the camera.
  Future<void> scanAgain() async {
    await tigil();
    _document = null;
    _dateOffers.clear();
    _lastSaved = null;
    _pendingSave = null;
    _hint = null;
    _phase = BasahinPhase.aiming;
    safeNotify();
    if (_cameraReady) await _camera.startGuidance(onFrame);
  }

  // ---- Date reminders (confirm first) ----

  /// "Oo" to the reminder offer: creates the reminder (never for a past
  /// date) and moves to the next offer.
  Future<void> acceptDateOffer() async {
    final offer = dateOffer;
    if (offer == null) return;
    _dateOffers.removeAt(0);
    final s = _settings.settings;
    // PA-07: the evening before and the morning of; past ones are left out.
    final due = Reminder.forEventDate(
      type: offer.reminderType,
      title: _reminderTitle(offer),
      date: offer.date,
      hasTime: offer.hasTime,
      now: _clock.now(),
      eveningHour: s.eveningHour,
      eveningMinute: s.eveningMinute,
      morningHour: s.morningHour,
      morningMinute: s.morningMinute,
      linkedMemoryId: _lastSaved?.id,
    );
    try {
      if (due.isEmpty) throw const ValidationException('due_at', 'Past');
      for (final r in due) {
        await _reminders.insert(r);
      }
      await _paalala.sync();
      safeNotify();
      await say(
        due.length == 1
            ? ReplyTemplates.reminderSet(due.first.dueAt)
            : ReplyTemplates.reminderPairSet(due.first.dueAt, due.last.dueAt),
        pattern: FeedbackPattern.success,
      );
    } on ValidationException {
      safeNotify();
      await say(ReplyTemplates.reminderPast, pattern: FeedbackPattern.error);
    }
    await _offerNext();
  }

  /// "Hindi" to the reminder offer.
  Future<void> declineDateOffer() async {
    if (dateOffer == null) return;
    _dateOffers.removeAt(0);
    safeNotify();
    await say(ReplyTemplates.unchanged);
    await _offerNext();
  }

  Future<void> _offerNext() async {
    final next = dateOffer;
    if (next != null) {
      await say(
        ReplyTemplates.dateOffer(next),
        pattern: FeedbackPattern.confirm,
      );
    }
  }

  String _reminderTitle(DetectedDate d) {
    final doc = _document;
    final first = doc == null || doc.isEmpty ? '' : doc.lines.first.text.trim();
    final label = ReplyTemplates.dateLabel(d.label);
    final name = first.length > 40 ? '${first.substring(0, 39)}…' : first;
    final title = name.isEmpty ? label : '$name: $label';
    return dosePatternSafe(title);
  }

  /// Reminder titles never carry a dose; drop the document name if it has
  /// one.
  static String dosePatternSafe(String title) =>
      dosePattern.hasMatch(title) ? 'Paalala mula sa Basahin' : title;

  // ---- Save (Level 2a: save, announce, offer "Mali") ----

  /// "I-save ito": a short template summary as a document memory.
  Future<void> saveDocument() async {
    final doc = _document;
    if (doc == null) return;
    final summary = _rules.summarize(doc, now: _clock.now());
    final memory = Memory(
      category: MemoryCategory.document,
      item: summary.title,
      content: summary.content,
      eventDate: summary.date,
      createdAt: _clock.now(),
      source: MemorySource.basahin,
    );
    if (_settings.settings.autoSave) {
      await _save(memory);
    } else {
      _pendingSave = memory;
      safeNotify();
      await say(
        ReplyTemplates.confirmSave(memory),
        pattern: FeedbackPattern.confirm,
      );
    }
  }

  /// Prepares an extracted item (date, phone number, amount, or location) for
  /// saving as [MemoryCategory.document] with `source: 'basahin'` after `CC-03`
  /// confirmation.
  Future<void> saveExtractedItem({
    required String item,
    required String content,
    DateTime? eventDate,
  }) async {
    final memory = Memory(
      category: MemoryCategory.document,
      item: item,
      content: content,
      eventDate: eventDate,
      createdAt: _clock.now(),
      source: MemorySource.basahin,
    );
    _pendingSave = memory;
    safeNotify();
    await say(
      ReplyTemplates.confirmSave(memory),
      pattern: FeedbackPattern.confirm,
    );
  }

  /// Offers a Paalala reminder for a specific future [DetectedDate].
  Future<void> offerDateReminder(DetectedDate d) async {
    final now = _clock.now();
    if (!d.offersReminder(now)) return;
    _dateOffers.remove(d);
    _dateOffers.insert(0, d);
    safeNotify();
    await say(ReplyTemplates.dateOffer(d), pattern: FeedbackPattern.confirm);
  }

  /// "Oo" when auto-save is off.
  Future<void> confirmSave() async {
    final memory = _pendingSave;
    if (memory == null) return;
    _pendingSave = null;
    await _save(memory);
  }

  /// "Hindi" when auto-save is off.
  Future<void> rejectSave() async {
    if (_pendingSave == null) return;
    _pendingSave = null;
    safeNotify();
    await say(ReplyTemplates.cancelled);
  }

  Future<void> _save(Memory memory) async {
    _lastSaved = await _memories.save(memory);
    safeNotify();
    await say(
      ReplyTemplates.savedMemory(_lastSaved!),
      pattern: FeedbackPattern.success,
    );
  }

  /// "Mali": removes what was just saved.
  Future<void> undoSave() async {
    final saved = _lastSaved;
    if (saved?.id == null) return;
    await _memories.delete(saved!.id!);
    _lastSaved = null;
    safeNotify();
    await say(ReplyTemplates.undone);
  }

  // ---- Questions about the document ----

  /// "Magtanong" by voice: shows "Narinig ko po: ..." before answering.
  Future<void> askBySpeech() async {
    if (_listening) return;
    await tigil();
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
    _listening = true;
    _heard = '';
    safeNotify();
    await say(ReplyTemplates.askPrompt);
    final result = await _speech.listenOnce(
      localeId: _settings.settings.language.speechLocale,
      onPartial: (text) {
        _heard = text;
        safeNotify();
      },
    );
    _listening = false;
    safeNotify();
    if (!result.hasText) {
      await say(ReplyTemplates.pakiulit, pattern: FeedbackPattern.error);
      return;
    }
    _heard = result.text;
    safeNotify();
    await ask(result.text);
  }

  /// Answers only from the scanned text. Safety rules run first: urgent
  /// words show the call buttons; dose questions get the label's own words
  /// plus a referral (or the refusal when this is not a medicine label).
  Future<void> ask(String question) async {
    final doc = _document;
    if (doc == null || question.trim().isEmpty) return;
    await tigil();
    final reply = await DocumentAnswerer(
      ai: ai,
      rules: _rules,
      safety: _safety,
    ).answer(doc, question, now: _clock.now());
    switch (reply.kind) {
      case DocumentReplyKind.urgent:
        _urgent = true;
        safeNotify();
        await say(ReplyTemplates.urgent, pattern: FeedbackPattern.urgent);
      case DocumentReplyKind.labelWords:
        await say(ReplyTemplates.readLabel(reply.text!));
      case DocumentReplyKind.medicalRefusal:
        await say(ReplyTemplates.medicalRefusal);
      case DocumentReplyKind.quote:
        await say(ReplyTemplates.documentAnswer(reply.text!));
      case DocumentReplyKind.notFound:
        await say(ReplyTemplates.askNotFoundOffline);
        await readAloud();
    }
  }

  // ---- Urgent call buttons (the app never dials by itself) ----

  Future<void> callFamily() async {
    final phone = _familyPhone;
    if (phone == null || phone.isEmpty) return;
    await _calls.openDialer(phone);
  }

  Future<void> call911() => _calls.openDialer(CallService.emergencyNumber);

  void dismissUrgent() {
    _urgent = false;
    safeNotify();
  }

  // ---- Lifecycle ----

  /// Releases the camera when the screen closes.
  Future<void> stop() async {
    _active = false;
    _entry = const BasahinStart.camera();
    _stopRequested = true;
    await _progressSub?.cancel();
    _progressSub = null;
    await tts.stop();
    await _camera.close();
    _cameraReady = false;
  }

  @override
  void dispose() {
    unawaited(stop());
    super.dispose();
  }
}
