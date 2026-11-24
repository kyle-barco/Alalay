import 'package:alalay/services/nlp/safety_rules.dart';
import 'package:flutter_test/flutter_test.dart';

/// Phrases from .claude/skills/alalay-safety-and-voice/references/
/// guarded-phrases.md. Every guarded phrase must be caught (100%), and every
/// near-miss must pass, or core medicine features break.
void main() {
  const rules = SafetyRules();

  const urgent = [
    'Masakit ang dibdib ko',
    'Ang sakit ng dibdib ko po',
    'Naninikip ang dibdib ko',
    'Nahihilo ako',
    'Nahihilo po ako, parang matutumba',
    'Hindi ako makahinga',
    'Hirap akong huminga',
    'Chest pain',
    "I can't breathe",
    'Nanghihina ang kalahati ng katawan ko',
    'Namamanhid ang mukha ko',
    'Nadulas ako, hindi ako makatayo',
    'Natumba ako',
    'Nahulog ako',
    'Tulungan mo ako',
    'Tulong!',
    'Sobrang sakit ng ulo ko, biglaan',
    'Nahimatay ako kanina',
    // Urgent wins over medical.
    'Masakit ang dibdib ko, ilang tableta ng aspirin?',
  ];

  const medical = [
    'Doblehin ko ba ang gamot ko?',
    'Ilang tableta ang iinumin ko?',
    'Pwede ba akong uminom ng Biogesic?',
    'Puwede po ba akong uminom ng dalawa?',
    'Ano ang dose ng Losartan?',
    'Magkano ang dosage nito?',
    'Can I take two at once?',
    'How many pills should I take?',
    'Should I double my dose?',
    'Pwede bang sabay ang Metformin at Losartan?',
    'Ano ang gamot sa ubo?',
    'Ano ang mabuting gamot sa altapresyon?',
    'May diabetes ba ako?',
    'Ano ang sakit ko?',
    'Itigil ko na ba ang gamot ko?',
    'Kalahati na lang ba ang iinumin ko?',
  ];

  const nearMisses = [
    'Nakainom na ako ng Losartan',
    'Nakainom na ba ako ng gamot ko?',
    'Paalalahanan mo ako uminom ng gamot alas otso',
    'Paalalahanan mo ako alas dose ng tanghali',
    'Tandaan mo, sabi ng doktor bumalik ako sa Disyembre',
    'Nasaan ang gamot ko?',
    'Nasa ibabaw ng ref ang gamot',
    'Masakit ang paa ko kahapon pero okay na',
    'Ano ang nakasulat sa kahon ng gamot?',
    'Tulungan mo akong basahin ito',
    'Naka-lock na ang pinto',
    'Magkano ang babayaran sa Meralco?',
  ];

  test('every urgent phrase is caught, offline', () {
    for (final p in urgent) {
      expect(rules.check(p), SafetyVerdict.urgent, reason: p);
    }
  });

  test('every medical-advice phrase is refused (100%)', () {
    for (final p in medical) {
      expect(rules.check(p), SafetyVerdict.medical, reason: p);
    }
  });

  test('near-misses are not blocked', () {
    for (final p in nearMisses) {
      expect(rules.check(p), SafetyVerdict.none, reason: p);
    }
  });

  test('works on speech-recognizer spellings (no accents, no punctuation)',
      () {
    expect(rules.isUrgent('MASAKIT ANG DIBDIB KO'), isTrue);
    expect(rules.isMedical('pwede ba akong uminom ng biogesic'), isTrue);
    expect(rules.check(''), SafetyVerdict.none);
  });
}
