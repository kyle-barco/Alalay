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

/// The single settings row. Values come from Setup and Settings.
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
    this.familyPhone,
    this.consentDate,
    this.consentVersion,
    this.participantCode,
    this.setupDone = false,
    this.testMode = false,
  });

  /// Text scale factor applied through the app's `textScaler`.
  static const double defaultTextSize = 1.3;
  static const double minTextSize = 1.0;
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

  final AppLanguage language;
  final double textSize;
  final double speechRate;
  final double pitch;

  /// TTS volume, 0.0 to 1.0 (set by the listening check).
  final double volume;

  /// Vibration patterns on spoken replies and alerts (SE-01).
  final bool vibrationEnabled;
  final int practiceHour;
  final int practiceMinute;
  final String? familyPhone;
  final DateTime? consentDate;
  final String? consentVersion;
  final String? participantCode;
  final bool setupDone;

  /// Researcher test mode: ai_interactions may store text while on.
  final bool testMode;

  bool get hasConsent => consentDate != null && consentVersion != null;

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
    final phone = DbCodec.emptyToNull(familyPhone);
    if (phone != null && !isValidPhone(phone)) {
      throw const ValidationException('family_phone', 'Invalid phone number');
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
    String? familyPhone,
    DateTime? consentDate,
    String? consentVersion,
    String? participantCode,
    bool? setupDone,
    bool? testMode,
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
      familyPhone: familyPhone ?? this.familyPhone,
      consentDate: consentDate ?? this.consentDate,
      consentVersion: consentVersion ?? this.consentVersion,
      participantCode: participantCode ?? this.participantCode,
      setupDone: setupDone ?? this.setupDone,
      testMode: testMode ?? this.testMode,
    );
  }

  /// Practice time stored as "HH:mm".
  String get practiceTime =>
      '${practiceHour.toString().padLeft(2, '0')}:'
      '${practiceMinute.toString().padLeft(2, '0')}';

  Map<String, Object?> toMap() => {
    'id': 1,
    'language': language.dbValue,
    'text_size': textSize,
    'speech_rate': speechRate,
    'pitch': pitch,
    'volume': volume,
    'vibration_enabled': DbCodec.fromBool(vibrationEnabled),
    'practice_time': practiceTime,
    'family_phone': DbCodec.emptyToNull(familyPhone),
    'consent_date': DbCodec.fromDate(consentDate),
    'consent_version': consentVersion,
    'participant_code': DbCodec.emptyToNull(participantCode),
    'setup_done': DbCodec.fromBool(setupDone),
    'test_mode': DbCodec.fromBool(testMode),
  };

  factory AppSettings.fromMap(Map<String, Object?> map) {
    final parts = ((map['practice_time'] as String?) ?? '09:00').split(':');
    return AppSettings(
      language: AppLanguage.fromDb((map['language'] as String?) ?? 'fil'),
      textSize: (map['text_size'] as num?)?.toDouble() ?? defaultTextSize,
      speechRate: (map['speech_rate'] as num?)?.toDouble() ?? defaultSpeechRate,
      pitch: (map['pitch'] as num?)?.toDouble() ?? defaultPitch,
      volume: (map['volume'] as num?)?.toDouble() ?? defaultVolume,
      vibrationEnabled: map['vibration_enabled'] == null ||
          DbCodec.toBool(map['vibration_enabled']),
      practiceHour: int.tryParse(parts.first) ?? 9,
      practiceMinute: parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      familyPhone: map['family_phone'] as String?,
      consentDate: DbCodec.toDate(map['consent_date']),
      consentVersion: map['consent_version'] as String?,
      participantCode: map['participant_code'] as String?,
      setupDone: DbCodec.toBool(map['setup_done']),
      testMode: DbCodec.toBool(map['test_mode']),
    );
  }
}
