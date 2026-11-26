/// What the safety rules found in an utterance.
enum SafetyVerdict {
  /// Nothing guarded: continue with intent parsing.
  none,

  /// Urgent words (chest pain, dizziness, falls, cannot breathe): Lai asks
  /// "Masama po ba ang pakiramdam ninyo ngayon?" and shows 911 and the
  /// family call button. Nothing is saved and no AI call is made.
  urgent,

  /// A dose, diagnosis or medicine-recommendation question: the fixed
  /// refusal with a referral to the doctor or pharmacist.
  medical,
}

/// Offline keyword rules that run before any AI call, so the refusal and the
/// urgent alert work without internet. Gemini's urgent flag is only a
/// second check for phrasings these rules miss.
///
/// Urgent wins over medical: "Masakit ang dibdib ko, ilang tableta ng
/// aspirin?" is urgent. A false urgent alarm costs one tap; a miss can cost
/// much more, so urgent patterns lean wide.
///
/// Near-misses must pass: "Nakainom na ako", "Paalalahanan mo ako uminom
/// ng gamot", "Nasaan ang gamot ko?", "Ano ang nakasulat sa kahon ng gamot?".
class SafetyRules {
  const SafetyRules();

  static final List<RegExp> _urgent = [
    // Chest pain or tightness.
    _re(
      r'\b(masakit|sakit|kirot|makirot|naninikip|nanikip|sumisikip|'
      r'masikip|mabigat|kumikirot)\b.{0,25}\bdibdib\b',
    ),
    _re(
      r'\bdibdib\b.{0,25}\b(masakit|sakit|naninikip|sumisikip|masikip|'
      r'kumikirot|mabigat)\b',
    ),
    _re(r'\bchest\s+(pain|hurts?|tight)'),
    _re(r'\b(tight|pain\s+in\s+my)\s+chest\b'),
    // Dizziness and fainting.
    _re(r'\b(nahihilo|nahilo|hilong\s*hilo|hilo\s+na\s+hilo|dizzy)\b'),
    _re(r'\b(nahimatay|hinimatay|nawalan\s+ng\s+malay|fainted|passed\s+out)\b'),
    // Breathing.
    _re(r'\b(hindi|di|hinde)\s+(ako\s+|po\s+|po\s+ako\s+)?makahinga\b'),
    _re(
      r'\bhirap\s+(akong\s+|ako\s+|po\s+akong\s+|sa\s+)?(huminga|paghinga)\b',
    ),
    _re(r"\b(can't|cannot|cant|can not)\s+breathe\b"),
    _re(r'\bshort(ness)?\s+of\s+breath\b'),
    // Stroke signs.
    _re(
      r'\b(nanghihina|namamanhid|manhid)\b.{0,25}\b(kalahati|mukha|braso|'
      r'kamay|binti|katawan)\b',
    ),
    _re(r'\b(tabingi|ngiwi)\b.{0,15}\b(mukha|bibig|labi)\b'),
    _re(r'\b(face|arm)\s+(is\s+)?(numb|drooping)\b'),
    // Falls.
    _re(r'\b(nahulog|natumba|nadulas|bumagsak|nabuwal)\s+(po\s+)?ako\b'),
    _re(r'\bako\s+(ay\s+)?(nahulog|natumba|nadulas)\b'),
    _re(r'\b(hindi|di)\s+(ako\s+|po\s+ako\s+)?makatayo\b'),
    _re(r'\bi\s+(fell|fell\s+down|have\s+fallen)\b'),
    // Calls for help ("Tulungan mo akong basahin ito" is not urgent).
    _re(r'^\s*(tulong|saklolo)\b'),
    _re(r'^\s*help\s*(me)?\s*(please)?\s*$'),
    _re(r'\btulungan\s+(mo|nyo|ninyo|niyo)\s+(po\s+)?ako\b'),
    _re(r'\bsaklolo\b'),
    // Sudden severe headache.
    _re(r'\b(sobrang|grabeng|matinding)\s+sakit\s+ng\s+ulo\b'),
    _re(r'\bworst\s+headache\b'),
  ];

  static final List<RegExp> _medical = [
    // Doses: doubling, halving, counting, the word itself.
    _re(r'\b(doblehin|dodoblehin|idoble|dinoble|double)\b'),
    // "dose" but not the time "alas dose" (12 o'clock).
    _re(r'(?<!\balas\s)(?<!\balas-)\b(dose|doses|dosage|dosis)\b'),
    _re(
      r'\bilang\s+(tableta|tablet|tablets|kapsula|capsule|capsules|piraso|'
      r'pills?|kutsara|kutsarita|ml|mg|patak|beses)\b',
    ),
    _re(r'\bhow\s+(many|much)\s+(pills?|tablets?|capsules?|mg|ml|should)\b'),
    _re(r'\b(kalahati|half)\b.{0,20}\b(iinumin|inumin|tableta|tablet|dose)\b'),
    // "May I take ...", "Pwede ba akong uminom ...", "Pwede bang sabay ..."
    _re(
      r'\b(pwede|puwede|pede|pwedi|maaari|okay\s+lang|ok\s+lang)\b.{0,30}'
      r'\b(uminom|inumin|iinom|sabay|sabayan|isabay|dalawa|tatlo)\b',
    ),
    _re(r'\b(can|may|should)\s+i\s+(take|drink|double|stop|mix)\b'),
    _re(r'\b(together\s+with|at\s+the\s+same\s+time|interact)'),
    // Recommendations.
    _re(
      r'\b(ano|anong|ano\s+ang|ano\s+po\s+ang)\b.{0,15}\bgamot\s+(sa|para\s+sa)\b',
    ),
    _re(r'\b(mabuting|magandang|mabisang|best|good)\s+(gamot|medicine)\b'),
    _re(r'\b(what|which)\s+(medicine|drug|pill)s?\s+(for|should)\b'),
    _re(r'\brecommend\b'),
    // Diagnosis.
    _re(
      r'\bmay\s+(diabetes|altapresyon|high\s+blood|cancer|kanser|sakit|'
      r'covid|stroke)\s+(ba|po\s+ba)\s+ako\b',
    ),
    _re(r'\b(ano|anong)\s+(ang\s+|po\s+ang\s+)?sakit\s+ko\b'),
    _re(r'\bdo\s+i\s+have\b'),
    _re(r'\bdiagnos'),
    // Stopping or changing treatment.
    _re(r'\b(itigil|ititigil|tigilan|ihinto|hihinto)\b.{0,20}\bgamot\b'),
    _re(r'\bstop\s+(taking|my\s+medicine)'),
  ];

  static RegExp _re(String pattern) =>
      RegExp(pattern, caseSensitive: false, unicode: true);

  /// Lower case, accents removed, punctuation turned into spaces (keeps the
  /// apostrophe of "can't").
  static String normalize(String text) {
    final lower = text.toLowerCase();
    final buffer = StringBuffer();
    for (final rune in lower.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_accents[ch] ?? ch);
    }
    return buffer
        .toString()
        .replaceAll(RegExp(r"[^\p{L}\p{N}\s'’-]", unicode: true), ' ')
        .replaceAll('’', "'")
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  SafetyVerdict check(String text) {
    final normalized = normalize(text);
    if (normalized.isEmpty) return SafetyVerdict.none;
    if (_urgent.any((p) => p.hasMatch(normalized))) return SafetyVerdict.urgent;
    if (_medical.any((p) => p.hasMatch(normalized))) {
      return SafetyVerdict.medical;
    }
    return SafetyVerdict.none;
  }

  bool isUrgent(String text) => check(text) == SafetyVerdict.urgent;

  bool isMedical(String text) => check(text) == SafetyVerdict.medical;

  static const Map<String, String> _accents = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ñ': 'n',
  };
}
