import 'package:alalay/models/app_settings.dart';
import 'package:alalay/models/validation_exception.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final consent = DateTime(2026, 11, 23, 10);

  void expectInvalid(AppSettings s, String field) {
    expect(
      s.validate,
      throwsA(
        isA<ValidationException>().having((e) => e.field, 'field', field),
      ),
    );
  }

  group('AppSettings.isValidPhone', () {
    test('accepts digits with spaces, dashes and a leading plus', () {
      expect(AppSettings.isValidPhone('0917 123 4567'), isTrue);
      expect(AppSettings.isValidPhone('+63-917-123-4567'), isTrue);
      expect(AppSettings.isValidPhone('1234567'), isTrue);
      expect(AppSettings.isValidPhone('123456789012345'), isTrue);
    });

    test('rejects short, long, lettered and misplaced-plus numbers', () {
      expect(AppSettings.isValidPhone('123456'), isFalse);
      expect(AppSettings.isValidPhone('1234567890123456'), isFalse);
      expect(AppSettings.isValidPhone('0917abc4567'), isFalse);
      expect(AppSettings.isValidPhone('09+171234567'), isFalse);
      expect(AppSettings.isValidPhone(''), isFalse);
    });
  });

  group('AppSettings.validate', () {
    test('defaults are valid', () {
      expect(const AppSettings().validate, returnsNormally);
    });

    test('range edges are valid, just outside is not', () {
      expect(
        const AppSettings(
          textSize: 0.85,
          speechRate: 0.2,
          pitch: 0.5,
          volume: 0,
        ).validate,
        returnsNormally,
      );
      expect(
        const AppSettings(
          textSize: 2.2,
          speechRate: 0.7,
          pitch: 2.0,
          volume: 1,
        ).validate,
        returnsNormally,
      );
      expectInvalid(const AppSettings(textSize: 0.8), 'text_size');
      expectInvalid(const AppSettings(textSize: 2.3), 'text_size');
      expectInvalid(const AppSettings(speechRate: 0.1), 'speech_rate');
      expectInvalid(const AppSettings(speechRate: 0.8), 'speech_rate');
      expectInvalid(const AppSettings(pitch: 0.4), 'pitch');
      expectInvalid(const AppSettings(pitch: 2.1), 'pitch');
      expectInvalid(const AppSettings(volume: -0.1), 'volume');
      expectInvalid(const AppSettings(volume: 1.1), 'volume');
    });

    test('practice, evening and morning times are bounded', () {
      expectInvalid(const AppSettings(practiceHour: 24), 'practice_time');
      expectInvalid(const AppSettings(practiceMinute: 60), 'practice_time');
      expectInvalid(const AppSettings(practiceHour: -1), 'practice_time');
      expectInvalid(
        const AppSettings(eveningHour: 24),
        'date_reminder_evening',
      );
      expectInvalid(
        const AppSettings(morningMinute: 60),
        'date_reminder_morning',
      );
    });

    test('names to mask: at most 20, none containing the separator', () {
      final twenty = List.generate(20, (i) => 'Name$i');
      expect(AppSettings(namesToMask: twenty).validate, returnsNormally);
      expectInvalid(
        AppSettings(namesToMask: [...twenty, 'Extra']),
        'names_to_mask',
      );
      expectInvalid(
        const AppSettings(namesToMask: ['Ana|Ben']),
        'names_to_mask',
      );
    });

    test('senior name: up to 40 characters, round-trips through toMap', () {
      final s = AppSettings(seniorName: 'Lola Rosa');
      expect(s.validate, returnsNormally);
      expect(AppSettings.fromMap(s.toMap()).seniorName, 'Lola Rosa');
      expect(const AppSettings().toMap()['senior_name'], isNull);
      expectInvalid(
        AppSettings(seniorName: List.filled(41, 'a').join()),
        'senior_name',
      );
    });

    test('only a shared phone may use a lock', () {
      expectInvalid(const AppSettings(lockMethod: LockMethod.pin), 'lock');
      expect(
        const AppSettings(
          sharedPhone: true,
          lockMethod: LockMethod.pin,
        ).validate,
        returnsNormally,
      );
    });
  });

  group('AppSettings needsLock and hasConsent', () {
    test('needsLock needs a shared phone and a real method', () {
      expect(const AppSettings().needsLock, isFalse);
      expect(const AppSettings(sharedPhone: true).needsLock, isFalse);
      expect(
        const AppSettings(
          sharedPhone: true,
          lockMethod: LockMethod.fingerprint,
        ).needsLock,
        isTrue,
      );
    });

    test('hasConsent needs both date and version', () {
      expect(const AppSettings().hasConsent, isFalse);
      expect(AppSettings(consentDate: consent).hasConsent, isFalse);
      expect(
        AppSettings(consentDate: consent, consentVersion: 'v1').hasConsent,
        isTrue,
      );
    });
  });

  group('AppSettings map round-trip', () {
    test('toMap then fromMap keeps every field', () {
      final original = AppSettings(
        language: AppLanguage.english,
        textSize: 1.8,
        speechRate: 0.5,
        pitch: 1.2,
        volume: 0.6,
        vibrationEnabled: false,
        practiceHour: 7,
        practiceMinute: 5,
        eveningHour: 18,
        eveningMinute: 30,
        morningHour: 6,
        morningMinute: 15,
        autoSave: false,
        onlineAi: false,
        namesToMask: const ['Ana', 'Ben'],
        sharedPhone: true,
        lockMethod: LockMethod.pin,
        consentDate: consent,
        consentVersion: 'v1',
        participantCode: 'P-01',
        setupDone: true,
        testMode: true,
        setupTasksDone: const {SetupTask.family, SetupTask.medicines},
      );
      final copy = AppSettings.fromMap(original.toMap());
      expect(copy.toMap(), original.toMap());
      expect(copy.practiceTime, '07:05');
      expect(copy.namesToMask, ['Ana', 'Ben']);
      expect(copy.consentDate, consent);
      expect(copy.setupTasksDone, {SetupTask.medicines, SetupTask.family});
      expect(original.toMap()['setup_tasks_done'], 'medicines,family');
    });

    test('setup tasks: unknown names are ignored, empty means none', () {
      final s = AppSettings.fromMap({'setup_tasks_done': 'practice,nope,'});
      expect(s.setupTasksDone, {SetupTask.practice});
      expect(AppSettings.fromMap(const {}).setupTasksDone, isEmpty);
    });

    test('toMap trims names and drops empty ones', () {
      final map = const AppSettings(namesToMask: [' Ana ', '', '  ']).toMap();
      expect(map['names_to_mask'], 'Ana');
    });

    test('fromMap falls back to defaults for missing or malformed values', () {
      final s = AppSettings.fromMap({
        'practice_time': 'xx:yy',
        'date_reminder_evening': 'bad',
        'date_reminder_morning': null,
        'language': 'zz',
        'lock': 'weird',
      });
      expect(s.practiceHour, 9);
      expect(s.practiceMinute, 0);
      expect((s.eveningHour, s.eveningMinute), (19, 0));
      expect((s.morningHour, s.morningMinute), (8, 0));
      expect(s.language, AppLanguage.filipino);
      expect(s.lockMethod, LockMethod.none);
      expect(s.textSize, AppSettings.defaultTextSize);
      expect(s.vibrationEnabled, isTrue);
      expect(s.autoSave, isTrue);
      expect(s.sharedPhone, isFalse);
    });
  });
}
