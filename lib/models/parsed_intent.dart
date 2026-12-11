import 'memory.dart';
import 'validation_exception.dart';

/// Screens Lai can open by voice ("Lai, buksan ang Paalala").
enum AppScreen {
  home('home'),
  library('library'),
  lai('lai'),
  features('features'),
  profile('profile'),
  basahin('basahin'),
  paalala('paalala'),
  sanayin('sanayin'),
  pamilya('pamilya'),
  settings('settings');

  const AppScreen(this.wireValue);
  final String wireValue;

  static AppScreen? tryParse(String? value) {
    for (final s in values) {
      if (s.wireValue == value) return s;
    }
    return null;
  }
}

/// Every intent Lai understands. Gemini's response schema and the offline
/// parser both produce exactly this set.
enum IntentType {
  saveItemLocation('save_item_location'),
  saveHomeCheck('save_home_check'),
  logMedicine('log_medicine'),
  saveConversationNote('save_conversation_note'),
  savePersonalInfo('save_personal_info'),
  recall('recall'),
  setReminder('set_reminder'),
  edit('edit'),
  delete('delete'),
  openScreen('open_screen'),
  everydayQuestion('everyday_question'),
  medicalAdvice('medical_advice'),
  urgent('urgent'),
  unknown('unknown');

  const IntentType(this.wireValue);

  /// The string used in Gemini JSON and in ai_interactions.intent.
  final String wireValue;

  static IntentType? tryParse(String? value) {
    for (final t in values) {
      if (t.wireValue == value) return t;
    }
    return null;
  }

  /// Intents that add a new memory. Level 2a: saved at once, announced,
  /// and undone with "Mali" (or asked first when auto-save is off).
  bool get isSave => switch (this) {
    saveItemLocation ||
    saveHomeCheck ||
    logMedicine ||
    saveConversationNote ||
    savePersonalInfo => true,
    _ => false,
  };

  /// Level 2b: nothing changes until the senior answers "Oo".
  bool get needsConfirmation =>
      this == setReminder || this == edit || this == delete;

  /// The memory category a save intent writes to.
  MemoryCategory? get saveCategory => switch (this) {
    saveItemLocation => MemoryCategory.itemLocation,
    saveHomeCheck => MemoryCategory.homeCheck,
    logMedicine => MemoryCategory.medicineLog,
    saveConversationNote => MemoryCategory.conversationNote,
    savePersonalInfo => MemoryCategory.personalInfo,
    _ => null,
  };
}

/// Which engine produced the intent (logged as ai_interactions.path).
enum IntentPath {
  ai('ai'),
  rules('rules');

  const IntentPath(this.dbValue);
  final String dbValue;
}

/// The validated meaning of one utterance, from Gemini or the offline rules.
class ParsedIntent {
  const ParsedIntent({
    required this.intent,
    required this.originalText,
    required this.path,
    this.category,
    this.item,
    this.place,
    this.dateTime,
    this.medicineName,
    this.content,
    this.repeatRule,
    this.screen,
  });

  final IntentType intent;
  final String originalText;
  final IntentPath path;
  final MemoryCategory? category;
  final String? item;
  final String? place;

  /// The date/time mentioned ("bukas ng alas tres"), if any.
  final DateTime? dateTime;
  final String? medicineName;

  /// Free text for conversation notes, home-check state or personal info.
  final String? content;

  /// `daily@HH:mm` when the senior said "tuwing ...".
  final String? repeatRule;

  /// The screen to open, for [IntentType.openScreen].
  final AppScreen? screen;

  /// Builds the memory a save intent stores.
  Memory toMemory(DateTime now, {MemorySource source = MemorySource.lai}) {
    final cat = intent.saveCategory ?? category;
    if (cat == null) {
      throw ValidationException('intent', '${intent.wireValue} is not a save');
    }
    final memory = Memory(
      category: cat,
      item: cat == MemoryCategory.medicineLog ? (medicineName ?? item) : item,
      place: place,
      content: content,
      eventDate: dateTime,
      createdAt: now,
      source: source,
    );
    memory.validate();
    return memory;
  }

  ParsedIntent copyWith({
    IntentType? intent,
    MemoryCategory? category,
    String? item,
    String? place,
    DateTime? dateTime,
    String? medicineName,
    String? content,
  }) {
    return ParsedIntent(
      intent: intent ?? this.intent,
      originalText: originalText,
      path: path,
      category: category ?? this.category,
      item: item ?? this.item,
      place: place ?? this.place,
      dateTime: dateTime ?? this.dateTime,
      medicineName: medicineName ?? this.medicineName,
      content: content ?? this.content,
      repeatRule: repeatRule,
      screen: screen,
    );
  }

  @override
  String toString() =>
      'ParsedIntent(${intent.wireValue} via ${path.dbValue}, item: $item, '
      'place: $place, dateTime: $dateTime, medicine: $medicineName, '
      'content: $content, screen: ${screen?.wireValue})';
}
