import 'validation_exception.dart';

enum AppLanguage {
  filipino('fil'),
  english('en');

  const AppLanguage(this.dbValue);
  final String dbValue;

  /// Locale passed to speech_to_text (fil-PH, falling back to en-PH).
  String get speechLocale => this == filipino ? 'fil-PH' : 'en-PH';

  static AppLanguage fromDb(String value) =>
      values.firstWhere((l) => l.dbValue == value, orElse: () => filipino);
}

/// How the Library and Pamilya are locked on a shared phone.
enum LockMethod {
  /// Own phone: nothing is locked.
  none('none'),

  /// The phone's fingerprint (or face) unlock, with the PIN as fallback.
  fingerprint('fingerprint'),

  /// A 4-digit PIN only.
  pin('pin');

  const LockMethod(this.dbValue);
  final String dbValue;

  static LockMethod fromDb(String? value) =>
      values.firstWhere((m) => m.dbValue == value, orElse: () => none);
}

/// Light or dark look ("Itsura ng app"). [system] follows the phone.
enum AppThemeMode {
  system('system'),
  light('light'),
  dark('dark');

  const AppThemeMode(this.dbValue);
  final String dbValue;

  static AppThemeMode fromDb(String? value) =>
      values.firstWhere((m) => m.dbValue == value, orElse: () => system);
}

/// A personal task offered on Home after Setup, one card at a time, in
/// this order ("Ihanda ang Alalay"). Each has a "none" answer that also
/// counts as done.
enum SetupTask {
  medicines,
  family,
  practice,
  phoneLock;

  static SetupTask? fromName(String value) {
    for (final t in values) {
      if (t.name == value) return t;
    }
    return null;
  }
}

/// The single settings row. Values come from Setup and Profile.
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.filipino,
    this.textSize = defaultTextSize,
    this.speechRate = defaultSpeechRate,
    this.pitch = defaultPitch,
    this.volume = defaultVolume,
    this.vibrationEnabled = true,
    this.practiceHour = 9,
    this.practiceMinute = 0,
    this.eveningHour = 19,
    this.eveningMinute = 0,
    this.morningHour = 8,
    this.morningMinute = 0,
    this.autoSave = true,
    this.onlineAi = true,
    this.namesToMask = const [],
    this.seniorName,
    this.sharedPhone = false,
    this.lockMethod = LockMethod.none,
    this.consentDate,
    this.consentVersion,
    this.participantCode,
    this.setupDone = false,
    this.testMode = false,
    this.themeMode = AppThemeMode.system,
    this.setupTasksDone = const {},
  });

  /// Text scale factor applied through the app's `textScaler`.
  static const double defaultTextSize = 1.0;
  static const double minTextSize = 0.85;
  static const double maxTextSize = 2.2;

  /// flutter_tts rate on Android: 0.0 (slowest) to 1.0; 0.5 is normal.
  static const double defaultSpeechRate = 0.45;
  static const double minSpeechRate = 0.2;
  static const double maxSpeechRate = 0.7;

  /// "Mas mabagal" multiplies the rate by this for one replay.
  static const double slowerFactor = 0.7;

  static const double defaultPitch = 1.0;
  static const double minPitch = 0.5;
  static const double maxPitch = 2.0;

  static const double defaultVolume = 1.0;

  /// Choices shown in Setup and Settings. Each value sits inside its range
  /// above. Text has three sizes: 1 smaller, 2 the default, 3 larger.
  /// [maxTextSize] stays above the largest step so an older install's
  /// saved size still loads (it shows as the nearest step).
  static const List<double> textPresets = [0.85, defaultTextSize, 1.4];
  static const List<double> speechRatePresets = [0.3, 0.45, 0.6];
  static const List<double> pitchPresets = [0.8, 1.0, 1.3];
  static const List<double> volumePresets = [0.4, 0.7, 1.0];

  /// Index of the preset closest to [value].
  static int nearestPreset(List<double> presets, double value) {
    var best = 0;
    for (var i = 1; i < presets.length; i++) {
      if ((presets[i] - value).abs() < (presets[best] - value).abs()) best = i;
    }
    return best;
  }

  static const int maxNamesToMask = 20;
  static const int maxSeniorName = 40;

  final AppLanguage language;
  final double textSize;
  final double speechRate;
  final double pitch;

  /// TTS volume, 0.0 to 1.0 (set by the listening check).
  final double volume;

  /// Vibration patterns on spoken replies and alerts.
  final bool vibrationEnabled;
  final int practiceHour;
  final int practiceMinute;

  /// Date reminders (bills, appointments) fire the evening before and the
  /// morning of the date (PA-07).
  final int eveningHour;
  final int eveningMinute;
  final int morningHour;
  final int morningMinute;

  /// Save by default: Lai saves a new memory at once, says what it saved
  /// and offers "Mali". When false, Lai asks "Tama po ba?" first.
  final bool autoSave;

  /// "Gamitin ang online AI". When false, Lai and Basahin stay fully
  /// offline and nothing is sent to Gemini.
  final bool onlineAi;

  /// Senior and family names entered in Setup; the masking service turns
  /// them into [PANGALAN] before any Gemini call.
  final List<String> namesToMask;

  /// What Lai calls the senior ("Lola Rosa"); shown on Home and Profile.
  /// Always masked as [PANGALAN] before any AI call.
  final String? seniorName;

  /// Shared phones lock the Library and Pamilya.
  final bool sharedPhone;
  final LockMethod lockMethod;
  final DateTime? consentDate;
  final String? consentVersion;
  final String? participantCode;
  final bool setupDone;

  /// Researcher test mode: ai_interactions may store text while on.
  final bool testMode;

  /// Light, dark, or follow the phone.
  final AppThemeMode themeMode;

  /// Home setup cards already finished (or answered "none").
  final Set<SetupTask> setupTasksDone;

  bool get hasConsent => consentDate != null && consentVersion != null;

  /// True when the Library and Pamilya need the fingerprint or PIN.
  bool get needsLock => sharedPhone && lockMethod != LockMethod.none;

  /// Accepts digits, spaces, dashes and a leading "+"; 7 to 15 digits.
  static bool isValidPhone(String phone) {
    final cleaned = phone.replaceAll(RegExp(r'[\s-]'), '');
    return RegExp(r'^\+?\d{7,15}$').hasMatch(cleaned);
  }

  void validate() {
    if (textSize < minTextSize || textSize > maxTextSize) {
      throw ValidationException('text_size', 'Out of range: $textSize');
    }
    if (speechRate < minSpeechRate || speechRate > maxSpeechRate) {
      throw ValidationException('speech_rate', 'Out of range: $speechRate');
    }
    if (pitch < minPitch || pitch > maxPitch) {
      throw ValidationException('pitch', 'Out of range: $pitch');
    }
    if (volume < 0 || volume > 1) {
      throw ValidationException('volume', 'Out of range: $volume');
    }
    if (practiceHour < 0 || practiceHour > 23) {
      throw ValidationException('practice_time', 'Bad hour: $practiceHour');
    }
    if (practiceMinute < 0 || practiceMinute > 59) {
      throw ValidationException('practice_time', 'Bad minute: $practiceMinute');
    }
    for (final (key, hour, minute) in [
      ('date_reminder_evening', eveningHour, eveningMinute),
      ('date_reminder_morning', morningHour, morningMinute),
    ]) {
      if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
        throw ValidationException(key, 'Bad time: $hour:$minute');
      }
    }
    if (namesToMask.length > maxNamesToMask) {
      throw const ValidationException('names_to_mask', 'Too many names');
    }
    if (namesToMask.any((n) => n.contains(_nameSeparator))) {
      throw const ValidationException('names_to_mask', 'Invalid name');
    }
    if ((seniorName?.length ?? 0) > maxSeniorName) {
      throw const ValidationException('senior_name', 'Name too long');
    }
    if (!sharedPhone && lockMethod != LockMethod.none) {
      throw const ValidationException('lock', 'Only shared phones lock');
    }
  }

  AppSettings copyWith({
    AppLanguage? language,
    double? textSize,
    double? speechRate,
    double? pitch,
    double? volume,
    bool? vibrationEnabled,
    int? practiceHour,
    int? practiceMinute,
    int? eveningHour,
    int? eveningMinute,
    int? morningHour,
    int? morningMinute,
    bool? autoSave,
    bool? onlineAi,
    List<String>? namesToMask,
    String? seniorName,
    bool? sharedPhone,
    LockMethod? lockMethod,
    DateTime? consentDate,
    String? consentVersion,
    String? participantCode,
    bool? setupDone,
    bool? testMode,
    AppThemeMode? themeMode,
    Set<SetupTask>? setupTasksDone,
  }) {
    return AppSettings(
      language: language ?? this.language,
      textSize: textSize ?? this.textSize,
      speechRate: speechRate ?? this.speechRate,
      pitch: pitch ?? this.pitch,
      volume: volume ?? this.volume,
      vibrationEnabled: vibrationEnabled ?? this.vibrationEnabled,
      practiceHour: practiceHour ?? this.practiceHour,
      practiceMinute: practiceMinute ?? this.practiceMinute,
      eveningHour: eveningHour ?? this.eveningHour,
      eveningMinute: eveningMinute ?? this.eveningMinute,
      morningHour: morningHour ?? this.morningHour,
      morningMinute: morningMinute ?? this.morningMinute,
      autoSave: autoSave ?? this.autoSave,
      onlineAi: onlineAi ?? this.onlineAi,
      namesToMask: namesToMask ?? this.namesToMask,
      seniorName: seniorName ?? this.seniorName,
      sharedPhone: sharedPhone ?? this.sharedPhone,
      lockMethod: lockMethod ?? this.lockMethod,
      consentDate: consentDate ?? this.consentDate,
      consentVersion: consentVersion ?? this.consentVersion,
      participantCode: participantCode ?? this.participantCode,
      setupDone: setupDone ?? this.setupDone,
      testMode: testMode ?? this.testMode,
      themeMode: themeMode ?? this.themeMode,
      setupTasksDone: setupTasksDone ?? this.setupTasksDone,
    );
  }

  /// Practice time stored as "HH:mm".
  String get practiceTime =>
      '${practiceHour.toString().padLeft(2, '0')}:'
      '${practiceMinute.toString().padLeft(2, '0')}';

  static const String _nameSeparator = '|';

  static String _hhmm(int hour, int minute) =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// Parses "HH:mm"; falls back to [hour]:00 when missing or malformed.
  static (int, int) _parseTime(Object? value, int hour) {
    final parts = ((value as String?) ?? '').split(':');
    if (parts.length != 2) return (hour, 0);
    return (int.tryParse(parts[0]) ?? hour, int.tryParse(parts[1]) ?? 0);
  }

  Map<String, Object?> toMap() => {
    'id': 1,
    'language': language.dbValue,
    'text_size': textSize,
    'speech_rate': speechRate,
    'pitch': pitch,
    'volume': volume,
    'vibration_enabled': DbCodec.fromBool(vibrationEnabled),
    'practice_time': practiceTime,
    'date_reminder_evening': _hhmm(eveningHour, eveningMinute),
    'date_reminder_morning': _hhmm(morningHour, morningMinute),
    'auto_save': DbCodec.fromBool(autoSave),
    'online_ai': DbCodec.fromBool(onlineAi),
    'names_to_mask': namesToMask
        .map((n) => n.trim())
        .where((n) => n.isNotEmpty)
        .join(_nameSeparator),
    'senior_name': DbCodec.emptyToNull(seniorName),
    'shared_phone': DbCodec.fromBool(sharedPhone),
    'lock': lockMethod.dbValue,
    'consent_date': DbCodec.fromDate(consentDate),
    'consent_version': consentVersion,
    'participant_code': DbCodec.emptyToNull(participantCode),
    'setup_done': DbCodec.fromBool(setupDone),
    'test_mode': DbCodec.fromBool(testMode),
    'theme_mode': themeMode.dbValue,
    'setup_tasks_done': SetupTask.values
        .where(setupTasksDone.contains)
        .map((t) => t.name)
        .join(','),
  };

  factory AppSettings.fromMap(Map<String, Object?> map) {
    final parts = ((map['practice_time'] as String?) ?? '09:00').split(':');
    bool flag(String key, {bool fallback = false}) =>
        map[key] == null ? fallback : DbCodec.toBool(map[key]);
    final (eveningHour, eveningMinute) = _parseTime(
      map['date_reminder_evening'],
      19,
    );
    final (morningHour, morningMinute) = _parseTime(
      map['date_reminder_morning'],
      8,
    );
    return AppSettings(
      language: AppLanguage.fromDb((map['language'] as String?) ?? 'fil'),
      textSize: (map['text_size'] as num?)?.toDouble() ?? defaultTextSize,
      speechRate: (map['speech_rate'] as num?)?.toDouble() ?? defaultSpeechRate,
      pitch: (map['pitch'] as num?)?.toDouble() ?? defaultPitch,
      volume: (map['volume'] as num?)?.toDouble() ?? defaultVolume,
      vibrationEnabled: flag('vibration_enabled', fallback: true),
      practiceHour: int.tryParse(parts.first) ?? 9,
      practiceMinute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      eveningHour: eveningHour,
      eveningMinute: eveningMinute,
      morningHour: morningHour,
      morningMinute: morningMinute,
      autoSave: flag('auto_save', fallback: true),
      onlineAi: flag('online_ai', fallback: true),
      namesToMask: ((map['names_to_mask'] as String?) ?? '')
          .split(_nameSeparator)
          .where((n) => n.trim().isNotEmpty)
          .toList(),
      seniorName: map['senior_name'] as String?,
      sharedPhone: flag('shared_phone'),
      lockMethod: LockMethod.fromDb(map['lock'] as String?),
      consentDate: DbCodec.toDate(map['consent_date']),
      consentVersion: map['consent_version'] as String?,
      participantCode: map['participant_code'] as String?,
      setupDone: flag('setup_done'),
      testMode: flag('test_mode'),
      themeMode: AppThemeMode.fromDb(map['theme_mode'] as String?),
      setupTasksDone: ((map['setup_tasks_done'] as String?) ?? '')
          .split(',')
          .map(SetupTask.fromName)
          .whereType<SetupTask>()
          .toSet(),
    );
  }
}
