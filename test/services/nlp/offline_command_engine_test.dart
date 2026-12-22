import 'package:alalay/models/offline_command.dart';
import 'package:alalay/services/nlp/offline_command_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const engine = OfflineCommandEngine();
  final now = DateTime(2026, 12, 11, 10, 0);

  void expectIntent(String input, AppCommandIntent expected) {
    final m = engine.evaluate(input, now: now);
    expect(
      m.shouldExecute,
      isTrue,
      reason: 'Expected "$input" to execute ${expected.wireName}, got $m',
    );
    expect(
      m.intent,
      expected,
      reason: 'Expected "$input" -> ${expected.wireName}, got $m',
    );
  }

  group('Navigation commands (Filipino, English, Taglish)', () {
    test('NAVIGATE_HOME', () {
      for (final phrase in [
        'Pumunta sa Home.',
        'Buksan ang Home.',
        'Balik sa Home.',
        'Punta tayo sa main screen.',
        'Go to Home.',
        'Open the main page.',
        'Ilipat sa unang screen po.',
      ]) {
        expectIntent(phrase, AppCommandIntent.navigateHome);
      }
    });

    test('NAVIGATE_PAALALA', () {
      for (final phrase in [
        'Pumunta sa Paalala.',
        'Buksan ang Paalala.',
        'Punta tayo sa reminders.',
        'Tingnan ang mga paalala ko.',
        'Ipakita ang mga kailangan kong tandaan.',
        'Show my reminders.',
      ]) {
        expectIntent(phrase, AppCommandIntent.navigatePaalala);
      }
    });

    test('NAVIGATE_SANAYIN', () {
      for (final phrase in [
        'Buksan ang Sanayin.',
        'Gusto kong magsanay.',
        'Simulan natin ang practice.',
        'Punta tayo sa Sanayin.',
        "Let's practice.",
        'Mag-ensayo tayo.',
      ]) {
        expectIntent(phrase, AppCommandIntent.navigateSanayin);
      }
    });

    test('NAVIGATE_MAGSALITA', () {
      for (final phrase in [
        'Buksan ang Magsalita.',
        'Gusto kong magsalita.',
        'Pumunta sa Magsalita.',
      ]) {
        expectIntent(phrase, AppCommandIntent.navigateMagsalita);
      }
    });

    test('NAVIGATE_LAI', () {
      for (final phrase in [
        'Buksan si Lai.',
        'Punta tayo sa chat.',
        'Buksan ang chatbot.',
        'Gusto kong makipag-usap.',
      ]) {
        expectIntent(phrase, AppCommandIntent.navigateLai);
      }
    });

    test('NAVIGATE_SETTINGS', () {
      for (final phrase in [
        'Buksan ang Settings.',
        'Pumunta sa Settings.',
        'Baguhin ang settings.',
        'Gusto kong mag-adjust.',
        'Open preferences please.',
      ]) {
        expectIntent(phrase, AppCommandIntent.navigateSettings);
      }
    });

    test('NAVIGATE_BACK', () {
      for (final phrase in ['Balik tayo.', 'Bumalik po.', 'Go back.']) {
        expectIntent(phrase, AppCommandIntent.navigateBack);
      }
    });
  });

  group('Theme mode commands', () {
    test('SET_LIGHT_MODE', () {
      for (final phrase in [
        'Paki-linawan ang screen.',
        'Liwanagan mo ang screen.',
        'Gawing maliwanag.',
        'Paliwanagin ang display.',
        'Gusto ko ng light mode.',
        'Tanggalin ang dark mode.',
        'Switch to light mode.',
        'Make the screen lighter.',
        'Alisin ang madilim na tema.',
      ]) {
        expectIntent(phrase, AppCommandIntent.setLightMode);
      }
    });

    test('SET_DARK_MODE', () {
      for (final phrase in [
        'Padilimin ang screen.',
        'Gawing madilim.',
        'Paitim ang screen.',
        'Gusto ko ng dark mode.',
        'Switch to dark mode.',
        'Make the screen darker.',
        'Palitan ng night mode.',
      ]) {
        expectIntent(phrase, AppCommandIntent.setDarkMode);
      }
    });
  });

  group('Text size commands', () {
    test('INCREASE_TEXT_SIZE', () {
      for (final phrase in [
        'Pakilakihan ang text.',
        'Lakihan mo ang sulat.',
        'Palakihin ang mga letra.',
        'Hindi ko mabasa, lakihan mo.',
        'Mas malaking text.',
        'Palakihin ang mga nakasulat.',
        'Make the text bigger.',
        'Increase text size.',
        'Enlarge the font please.',
        'Masyadong maliit ang letra.',
      ]) {
        expectIntent(phrase, AppCommandIntent.increaseTextSize);
      }
    });

    test('DECREASE_TEXT_SIZE', () {
      for (final phrase in [
        'Paliitin ang text.',
        'Liitan ang mga letra.',
        'Masyadong malaki ang sulat.',
        'Bawasan ang laki ng text.',
        'Make the text smaller.',
        'Shrink the font.',
      ]) {
        expectIntent(phrase, AppCommandIntent.decreaseTextSize);
      }
    });

    test('RESET_TEXT_SIZE', () {
      for (final phrase in [
        'Ibalik sa normal ang text.',
        'Default na laki.',
        'Gawing normal ang sulat.',
        'Reset text size.',
        'Restore regular font.',
      ]) {
        expectIntent(phrase, AppCommandIntent.resetTextSize);
      }
    });
  });

  group('TTS volume commands', () {
    test('INCREASE_TTS_VOLUME', () {
      for (final phrase in [
        'Lakasan mo ang boses mo.',
        'Lakasan mo pa.',
        'Hindi kita marinig, lakasan mo.',
        'Mas malakas sana.',
        'Increase your voice.',
        'Speak louder.',
        'Taasan ang bolyum.',
      ]) {
        expectIntent(phrase, AppCommandIntent.increaseTtsVolume);
      }
    });

    test('DECREASE_TTS_VOLUME', () {
      for (final phrase in [
        'Hinaan mo ang boses mo.',
        'Mahina naman ang boses mo.',
        'Bawasan ang lakas.',
        'Magsalita ka nang mas mahina.',
        'Speak softer.',
        'Lower your voice.',
        'Masyadong malakas ang boses.',
      ]) {
        expectIntent(phrase, AppCommandIntent.decreaseTtsVolume);
      }
    });

    test('RESET_TTS_VOLUME', () {
      for (final phrase in [
        'Ibalik sa normal ang volume.',
        'Reset volume.',
        'Normal na lakas ng boses.',
      ]) {
        expectIntent(phrase, AppCommandIntent.resetTtsVolume);
      }
    });
  });

  group('TTS speed commands', () {
    test('DECREASE_TTS_SPEED', () {
      for (final phrase in [
        'Bagalan mo ang pagsasalita.',
        'Dahan-dahan lang.',
        'Masyado kang mabilis magsalita.',
        'Speak slower.',
        'Slow down.',
      ]) {
        expectIntent(phrase, AppCommandIntent.decreaseTtsSpeed);
      }
    });

    test('INCREASE_TTS_SPEED', () {
      for (final phrase in [
        'Bilisan mo nang kaunti.',
        'Mas mabilis kang magsalita.',
        'Speak faster.',
        'Speed up.',
      ]) {
        expectIntent(phrase, AppCommandIntent.increaseTtsSpeed);
      }
    });

    test('RESET_TTS_SPEED', () {
      for (final phrase in [
        'Ibalik sa normal ang bilis.',
        'Normal na bilis.',
        'Reset speech speed.',
      ]) {
        expectIntent(phrase, AppCommandIntent.resetTtsSpeed);
      }
    });
  });

  group('Word order, unseen synonyms, and STT phonetic misrecognitions', () {
    test('handles reordered words and polite fillers', () {
      expectIntent(
        'Ang sulat po, pakilakihan sana.',
        AppCommandIntent.increaseTextSize,
      );
      expectIntent(
        'Sa paalala tayo pumunta po.',
        AppCommandIntent.navigatePaalala,
      );
      expectIntent('Screen natin padilimin mo.', AppCommandIntent.setDarkMode);
    });

    test('handles Filipino phonetic STT misrecognitions', () {
      // p/f, e/i, o/u, d/r, 1-edit typos
      expectIntent('Pumunta sa palala.', AppCommandIntent.navigatePaalala);
      expectIntent('Padilimen ang iskrin.', AppCommandIntent.setDarkMode);
      expectIntent('Pakilakihan ang teks.', AppCommandIntent.increaseTextSize);
      expectIntent('Buksan ang setings.', AppCommandIntent.navigateSettings);
      expectIntent(
        'Bagalan mo ang pagsalita.',
        AppCommandIntent.decreaseTtsSpeed,
      );
    });
  });

  group('Confidence guards: negations, questions, ambiguity, non-commands', () {
    test('"bukas" as tomorrow is a reminder, not a request to open', () {
      for (final phrase in [
        'Paalala bukas ng 9 AM',
        'Paalala bukas',
        'Bukas ng 9 AM paalala',
        'Reminder bukas ng umaga',
      ]) {
        final m = engine.evaluate(phrase, now: now);
        expect(m.shouldExecute, isFalse, reason: phrase);
        expect(m.needsClarification, isFalse, reason: phrase);
      }
    });

    test('"Bukas ang ..." heard for "Buksan ang ..." still opens', () {
      expectIntent('Bukas ang Paalala.', AppCommandIntent.navigatePaalala);
      expectIntent('Bukas mo ang Paalala.', AppCommandIntent.navigatePaalala);
      expectIntent(
        'Tingnan ang mga paalala ko bukas.',
        AppCommandIntent.navigatePaalala,
      );
    });

    test('negated instructions never execute', () {
      for (final phrase in [
        'Huwag mong lakihan ang text.',
        'Wag padilimin ang screen.',
        'Ayoko ng dark mode.',
        'Do not increase text size.',
      ]) {
        final m = engine.evaluate(phrase, now: now);
        expect(m.shouldExecute, isFalse, reason: phrase);
        expect(m.negated, isTrue, reason: phrase);
      }
    });

    test('questions about settings do not change settings', () {
      for (final phrase in [
        'Ano ang ibig sabihin ng Light Mode?',
        'What is Dark Mode?',
        'Paano gumagana ang Settings?',
      ]) {
        final m = engine.evaluate(phrase, now: now);
        expect(m.shouldExecute, isFalse, reason: phrase);
        expect(m.isQuestion, isTrue, reason: phrase);
      }
    });

    test('ambiguous visibility complaint asks for clarification', () {
      final m = engine.evaluate('Hindi ko makita nang maayos.', now: now);
      expect(m.shouldExecute, isFalse);
      expect(m.needsClarification, isTrue);
      expect(m.confidence, CommandConfidence.medium);
      expect(m.clarification, CommandClarification.visibility);
    });

    test('ordinary memory/conversation utterances stay low confidence', () {
      for (final phrase in [
        'Nasaan ang salamin ko?',
        'Tandaan mo, nasa mesa ang susi ko.',
        'Nakainom na ako ng Losartan.',
        'Kumusta ka ngayon?',
      ]) {
        final m = engine.evaluate(phrase, now: now);
        expect(m.shouldExecute, isFalse, reason: phrase);
        expect(m.confidence, CommandConfidence.low, reason: phrase);
      }
    });
  });

  group('Wake-word stripping', () {
    test('detects standalone wake words', () {
      for (final w in ['Lai', 'Lai.', 'Hey Lai', 'Hello Lai!']) {
        expect(engine.isStandaloneWakeWord(w), isTrue, reason: w);
        final stripped = engine.stripWakeWord(w);
        expect(stripped.detected, isTrue, reason: w);
        expect(stripped.remainder, isEmpty, reason: w);
      }
    });

    test('strips wake word and executes combined command', () {
      final m = engine.evaluate('Lai, pumunta ka sa Paalala.', now: now);
      expect(m.wakeWordDetected, isTrue);
      expect(m.shouldExecute, isTrue);
      expect(m.intent, AppCommandIntent.navigatePaalala);

      final m2 = engine.evaluate('Hey Lai, pakilakihan ang text.', now: now);
      expect(m2.wakeWordDetected, isTrue);
      expect(m2.shouldExecute, isTrue);
      expect(m2.intent, AppCommandIntent.increaseTextSize);
    });
  });

  group('Follow-up context resolution', () {
    test('resolves "Lakihan mo pa" and "Isa pa" when text size is active', () {
      final ctx = CommandContext(
        subject: CommandContextSubject.textSize,
        lastIntent: AppCommandIntent.increaseTextSize,
        updatedAt: now.subtract(const Duration(seconds: 20)),
      );
      final m1 = engine.evaluate('Lakihan mo pa.', context: ctx, now: now);
      expect(m1.shouldExecute, isTrue);
      expect(m1.intent, AppCommandIntent.increaseTextSize);
      expect(m1.usedContext, isTrue);

      final m2 = engine.evaluate('Isa pa.', context: ctx, now: now);
      expect(m2.shouldExecute, isTrue);
      expect(m2.intent, AppCommandIntent.increaseTextSize);
      expect(m2.usedContext, isTrue);
    });

    test('asks for clarification on "Isa pa" when no fresh context exists', () {
      final mNoCtx = engine.evaluate('Isa pa.', now: now);
      expect(mNoCtx.shouldExecute, isFalse);
      expect(mNoCtx.needsClarification, isTrue);
      expect(mNoCtx.clarification, CommandClarification.followUp);

      final staleCtx = CommandContext(
        subject: CommandContextSubject.textSize,
        lastIntent: AppCommandIntent.increaseTextSize,
        updatedAt: now.subtract(const Duration(minutes: 10)),
      );
      final mStale = engine.evaluate('Isa pa.', context: staleCtx, now: now);
      expect(mStale.shouldExecute, isFalse);
      expect(mStale.needsClarification, isTrue);
    });

    test('old context does not override an unrelated new command', () {
      final ctx = CommandContext(
        subject: CommandContextSubject.textSize,
        lastIntent: AppCommandIntent.increaseTextSize,
        updatedAt: now.subtract(const Duration(seconds: 10)),
      );
      final m = engine.evaluate('Buksan ang Paalala.', context: ctx, now: now);
      expect(m.shouldExecute, isTrue);
      expect(m.intent, AppCommandIntent.navigatePaalala);
      expect(m.usedContext, isFalse);
    });
  });
}
