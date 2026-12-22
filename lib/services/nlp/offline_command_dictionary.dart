import '../../models/offline_command.dart';

/// A compositional rule: matching at least one token/phrase from each
/// [requiredGroups] yields [score], regardless of word order or filler words.
class CompositionalRule {
  const CompositionalRule({
    required this.intent,
    required this.requiredGroups,
    this.score = 0.88,
  });

  final AppCommandIntent intent;
  final List<List<String>> requiredGroups;
  final double score;
}

/// Comprehensive Filipino, English, and Taglish trigger dictionaries,
/// synonym groups, guards, and wake-word patterns for `OfflineCommandEngine`.
abstract final class OfflineCommandDictionary {
  // ---- Wake words ----

  /// Leading wake-word prefixes stripped before command evaluation.
  static final RegExp leadingWakeWord = RegExp(
    r'^(?:(?:hey|hello|hi|hoy|uy|ok|okay)\s+)?'
    r'(?:lai|lay|lae)\b[\s,.:;!?-]*',
    caseSensitive: false,
  );

  /// Standalone wake-word utterance ("Lai", "Hey Lai", "Hello Lai").
  static final RegExp standaloneWakeWord = RegExp(
    r'^(?:(?:hey|hello|hi|hoy|uy|ok|okay)\s+)?(?:lai|lay|lae)$',
    caseSensitive: false,
  );

  // ---- Action & target synonym groups ----

  static const List<String> navVerbs = [
    'pumunta',
    'punta',
    'puntahan',
    'buksan',
    'bukas',
    'open',
    'go',
    'goto',
    'show',
    'ipakita',
    'tingnan',
    'tignan',
    'silipin',
    'balik',
    'bumalik',
    'return',
    'lipat',
    'lumipat',
    'ilipat',
    'switch',
    'dalhin',
    'punta tayo',
    'tara',
    'simulan',
    'start',
    'baguhin',
    'adjust',
    'magadjust',
  ];

  static const List<String> homeTargets = [
    'home',
    'homescreen',
    'main',
    'main screen',
    'main page',
    'simula',
    'unang pahina',
    'unang screen',
    'bahay',
    'homepage',
  ];

  /// "bukas" meaning "tomorrow". It is also in [navVerbs] because speech
  /// recognizers write "Buksan ang ..." as "Bukas ang ...", so it means
  /// "open" only right before the thing to open.
  static final RegExp tomorrowPattern = RegExp(
    r'\bbukas\b(?! (?:po |mo |natin |nga )*(?:ang|yung|si)\b)',
  );

  static const List<String> paalalaTargets = [
    'paalala',
    'reminder',
    'reminders',
    'tandaan',
    'kailangan kong tandaan',
    'kailangan tandaan',
    'alarma',
    'schedule',
  ];

  static const List<String> sanayinTargets = [
    'sanayin',
    'magsanay',
    'pagsasanay',
    'practice',
    'ensayo',
    'magensayo',
    'ehersisyo',
    'quiz',
    'training',
  ];

  static const List<String> magsalitaTargets = ['magsalita', 'pagsasalita'];

  static const List<String> laiTargets = [
    'lai',
    'chat',
    'chatbot',
    'usap',
    'makipagusap',
    'kausapin',
    'kausap',
    'assistant',
  ];

  static const List<String> settingsTargets = [
    'settings',
    'setting',
    'seting',
    'setings',
    'preferences',
    'options',
    'ayos',
    'mga setting',
    'adjust',
    'magadjust',
  ];

  static const List<String> screenTargets = [
    'screen',
    'iskrin',
    'display',
    'tema',
    'theme',
    'kulay',
    'itsura',
    'background',
    'app',
  ];

  static const List<String> lightWords = [
    'light',
    'light mode',
    'lightmode',
    'maliwanag',
    'liwanag',
    'liwanagan',
    'paliwanagin',
    'pakilinawan',
    'linawan',
    'lighter',
    'brighter',
    'bright',
    'puti',
    'paputiin',
    'day mode',
  ];

  static const List<String> darkWords = [
    'dark',
    'dark mode',
    'darkmode',
    'madilim',
    'dilim',
    'padilimin',
    'pakidiliman',
    'diliman',
    'darker',
    'itim',
    'paitim',
    'paitimin',
    'night mode',
    'gabi',
  ];

  static const List<String> enableVerbs = [
    'gusto',
    'gawing',
    'gawin',
    'switch',
    'enable',
    'turn on',
    'use',
    'gamitin',
    'ilagay',
    'set',
    'make',
    'change',
    'palitan',
    'buksan',
    'open',
    'ion',
  ];

  static const List<String> removeVerbs = [
    'tanggalin',
    'alisin',
    'patayin',
    'disable',
    'turn off',
    'off',
    'ioff',
    'remove',
    'exit',
  ];

  static const List<String> textTargets = [
    'text',
    'teksto',
    'teks',
    'sulat',
    'nakasulat',
    'letra',
    'titik',
    'font',
    'fonts',
    'salita',
    'words',
    'letters',
    'laki',
    'size',
    'mabasa',
    'read',
  ];

  static const List<String> increaseSizeVerbs = [
    'lakihan',
    'pakilakihan',
    'palakihin',
    'pakipalakihin',
    'malaki',
    'malaking',
    'bigger',
    'larger',
    'large',
    'increase',
    'zoom in',
    'enlarge',
    'dagdagan',
    'taasan',
  ];

  static const List<String> decreaseSizeVerbs = [
    'liitan',
    'pakiliitan',
    'paliitin',
    'pakipaliitin',
    'maliit',
    'maliit na',
    'smaller',
    'small',
    'decrease',
    'reduce',
    'shrink',
    'zoom out',
    'bawasan',
    'babaan',
  ];

  static const List<String> resetWords = [
    'normal',
    'default',
    'reset',
    'restore',
    'ibalik',
    'orig',
    'original',
    'regular',
    'karaniwan',
    'dati',
  ];

  static const List<String> voiceTargets = [
    'boses',
    'voice',
    'volume',
    'bolyum',
    'tunog',
    'sound',
    'audio',
    'lakas',
    'salita',
    'speak',
    'magsalita',
  ];

  static const List<String> louderVerbs = [
    'lakasan',
    'pakilakasan',
    'palakasin',
    'malakas',
    'louder',
    'loud',
    'increase',
    'raise',
    'taasan',
    'up',
    'boost',
    'dagdagan',
  ];

  static const List<String> softerVerbs = [
    'hinaan',
    'pakihinaan',
    'pahinain',
    'mahina',
    'softer',
    'soft',
    'quieter',
    'quiet',
    'lower',
    'decrease',
    'reduce',
    'bawasan',
    'babaan',
    'down',
  ];

  static const List<String> speedTargets = [
    'bilis',
    'speed',
    'rate',
    'pace',
    'pagsasalita',
    'salita',
    'boses',
    'speak',
    'magsalita',
    'talking',
    'talk',
    'reading',
    'pagbasa',
  ];

  static const List<String> slowerVerbs = [
    'bagalan',
    'pakibagalan',
    'pabagalin',
    'mabagal',
    'dahan',
    'dahandahan',
    'slower',
    'slow',
    'slowdown',
    'decrease',
    'reduce',
    'bawasan',
  ];

  static const List<String> fasterVerbs = [
    'bilisan',
    'pakibilisan',
    'pabilisin',
    'mabilis',
    'faster',
    'fast',
    'quicker',
    'quick',
    'speed up',
    'speedup',
    'increase',
  ];

  // ---- Representative phrase bank (matched fuzzily via TextMatcher) ----

  static const Map<AppCommandIntent, List<String>> intentPhrases = {
    AppCommandIntent.navigateHome: [
      'pumunta sa home',
      'buksan ang home',
      'balik sa home',
      'punta tayo sa main screen',
      'go to home',
      'open the main page',
      'open home screen',
      'home screen',
      'balik sa simula',
    ],
    AppCommandIntent.navigatePaalala: [
      'pumunta sa paalala',
      'buksan ang paalala',
      'punta tayo sa reminders',
      'tingnan ang mga paalala ko',
      'ipakita ang mga kailangan kong tandaan',
      'show my reminders',
      'open reminders',
      'go to reminders',
    ],
    AppCommandIntent.navigateSanayin: [
      'buksan ang sanayin',
      'gusto kong magsanay',
      'simulan natin ang practice',
      'punta tayo sa sanayin',
      'lets practice',
      'let us practice',
      'start practice',
      'open practice',
      'mag practice tayo',
      'mag ensayo tayo',
    ],
    AppCommandIntent.navigateMagsalita: [
      'buksan ang magsalita',
      'gusto kong magsalita',
      'pumunta sa magsalita',
      'open magsalita',
      'go to magsalita',
    ],
    AppCommandIntent.navigateLai: [
      'buksan si lai',
      'punta tayo sa chat',
      'buksan ang chatbot',
      'gusto kong makipag usap',
      'open chat',
      'open lai',
      'go to chat',
      'talk to lai',
    ],
    AppCommandIntent.navigateSettings: [
      'buksan ang settings',
      'pumunta sa settings',
      'baguhin ang settings',
      'gusto kong mag adjust',
      'open settings',
      'go to settings',
      'change settings',
      'ayos ng app',
    ],
    AppCommandIntent.navigateBack: [
      'balik tayo',
      'bumalik tayo',
      'bumalik',
      'balik na',
      'go back',
      'back please',
      'previous screen',
      'nakaraang screen',
      'balik sa dati',
    ],
    AppCommandIntent.setLightMode: [
      'pakilinawan ang screen',
      'liwanagan mo ang screen',
      'gawing maliwanag',
      'paliwanagin ang display',
      'gusto ko ng light mode',
      'tanggalin ang dark mode',
      'switch to light mode',
      'make the screen lighter',
      'enable light mode',
      'turn off dark mode',
      'light mode please',
    ],
    AppCommandIntent.setDarkMode: [
      'padilimin ang screen',
      'gawing madilim',
      'paitim ang screen',
      'gusto ko ng dark mode',
      'switch to dark mode',
      'make the screen darker',
      'enable dark mode',
      'dark mode please',
      'turn on dark mode',
    ],
    AppCommandIntent.increaseTextSize: [
      'pakilakihan ang text',
      'lakihan mo ang sulat',
      'palakihin ang mga letra',
      'hindi ko mabasa lakihan mo',
      'mas malaking text',
      'palakihin ang mga nakasulat',
      'make the text bigger',
      'increase text size',
      'bigger text',
      'larger font',
      'masyadong maliit ang sulat',
      'masyadong maliit ang letra',
    ],
    AppCommandIntent.decreaseTextSize: [
      'paliitin ang text',
      'liitan ang mga letra',
      'masyadong malaki ang sulat',
      'masyadong malaki ang text',
      'bawasan ang laki ng text',
      'make the text smaller',
      'decrease text size',
      'smaller text',
      'smaller font',
    ],
    AppCommandIntent.resetTextSize: [
      'ibalik sa normal ang text',
      'default na laki',
      'gawing normal ang sulat',
      'reset text size',
      'normal text size',
      'ibalik sa dati ang laki ng letra',
    ],
    AppCommandIntent.increaseTtsVolume: [
      'lakasan mo ang boses mo',
      'lakasan mo pa',
      'hindi kita marinig lakasan mo',
      'hindi kita marinig',
      'mas malakas sana',
      'increase your voice',
      'speak louder',
      'volume up',
      'louder please',
      'taasan ang volume',
    ],
    AppCommandIntent.decreaseTtsVolume: [
      'hinaan mo ang boses mo',
      'mahina naman ang boses mo',
      'bawasan ang lakas',
      'magsalita ka nang mas mahina',
      'speak softer',
      'lower your voice',
      'volume down',
      'hinaan ang volume',
      'masyadong malakas ang boses',
      'quieter please',
    ],
    AppCommandIntent.resetTtsVolume: [
      'ibalik sa normal ang volume',
      'normal na lakas ng boses',
      'reset volume',
      'default volume',
      'normal na volume',
    ],
    AppCommandIntent.decreaseTtsSpeed: [
      'bagalan mo ang pagsasalita',
      'dahan dahan lang',
      'masyado kang mabilis magsalita',
      'speak slower',
      'slow down',
      'slower please',
      'mas mabagal magsalita',
      'bagalan mo pa',
    ],
    AppCommandIntent.increaseTtsSpeed: [
      'bilisan mo nang kaunti',
      'mas mabilis kang magsalita',
      'speak faster',
      'speed up',
      'faster please',
      'masyadong mabagal magsalita',
      'bilisan mo pa',
    ],
    AppCommandIntent.resetTtsSpeed: [
      'ibalik sa normal ang bilis',
      'normal na bilis',
      'reset speech speed',
      'normal speech rate',
      'default speed',
    ],
  };

  // ---- Compositional rules (action + target, order-independent) ----

  static const List<CompositionalRule> compositionalRules = [
    // Navigation
    CompositionalRule(
      intent: AppCommandIntent.navigateHome,
      requiredGroups: [navVerbs, homeTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.navigatePaalala,
      requiredGroups: [navVerbs, paalalaTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.navigateSanayin,
      requiredGroups: [navVerbs, sanayinTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.navigateMagsalita,
      requiredGroups: [navVerbs, magsalitaTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.navigateLai,
      requiredGroups: [navVerbs, laiTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.navigateSettings,
      requiredGroups: [navVerbs, settingsTargets],
    ),

    // Theme: Light Mode
    CompositionalRule(
      intent: AppCommandIntent.setLightMode,
      requiredGroups: [lightWords, screenTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.setLightMode,
      requiredGroups: [enableVerbs, lightWords],
    ),
    CompositionalRule(
      intent: AppCommandIntent.setLightMode,
      requiredGroups: [removeVerbs, darkWords],
    ),

    // Theme: Dark Mode
    CompositionalRule(
      intent: AppCommandIntent.setDarkMode,
      requiredGroups: [darkWords, screenTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.setDarkMode,
      requiredGroups: [enableVerbs, darkWords],
    ),
    CompositionalRule(
      intent: AppCommandIntent.setDarkMode,
      requiredGroups: [removeVerbs, lightWords],
    ),

    // Text size
    CompositionalRule(
      intent: AppCommandIntent.resetTextSize,
      requiredGroups: [resetWords, textTargets],
      score: 0.90,
    ),
    CompositionalRule(
      intent: AppCommandIntent.increaseTextSize,
      requiredGroups: [increaseSizeVerbs, textTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.decreaseTextSize,
      requiredGroups: [decreaseSizeVerbs, textTargets],
    ),

    // TTS Volume
    CompositionalRule(
      intent: AppCommandIntent.resetTtsVolume,
      requiredGroups: [resetWords, voiceTargets],
      score: 0.90,
    ),
    CompositionalRule(
      intent: AppCommandIntent.increaseTtsVolume,
      requiredGroups: [louderVerbs, voiceTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.decreaseTtsVolume,
      requiredGroups: [softerVerbs, voiceTargets],
    ),

    // TTS Speed
    CompositionalRule(
      intent: AppCommandIntent.resetTtsSpeed,
      requiredGroups: [resetWords, speedTargets],
      score: 0.90,
    ),
    CompositionalRule(
      intent: AppCommandIntent.decreaseTtsSpeed,
      requiredGroups: [slowerVerbs, speedTargets],
    ),
    CompositionalRule(
      intent: AppCommandIntent.increaseTtsSpeed,
      requiredGroups: [fasterVerbs, speedTargets],
    ),
  ];

  // ---- Guards: negation, questions, and visibility ambiguity ----

  /// Prohibition / refusal expressions that block command execution.
  static final RegExp negationPattern = RegExp(
    r'\b(?:huwag|wag|ayoko|ayaw|dont|do\s+not|never|stop\s+changing|'
    r'hindi\s+kailangan|wag\s+na|huwag\s+na)\b',
  );

  /// Informational / explanatory questions about settings or features.
  static final RegExp explanationQuestionPattern = RegExp(
    r'^(?:ano|anong|ano\s+ang|what|how|paano|bakit|why|explain|ipaliwanag)\b',
  );

  static final RegExp explanationKeywords = RegExp(
    r'\b(?:ibig\s+sabihin|meaning|mean|means|definition|para\s+saan|'
    r'gumagana|works|explain|ipaliwanag|difference|pagkakaiba|'
    r'what\s+is|what\s+does|ano\s+ang|anong)\b',
  );

  /// Ambiguous visibility complaints that should ask for clarification
  /// instead of guessing between larger text and Light Mode.
  static const List<String> visibilityAmbiguityPhrases = [
    'hindi ko makita nang maayos',
    'hindi ko makita ng maayos',
    'hindi ko makita',
    'malabo ang screen',
    'ang labo ng screen',
    'ang labo',
    'cant see clearly',
    'cannot see clearly',
    'hard to see',
    'blurry screen',
  ];

  // ---- Follow-up patterns ----

  static const List<String> genericMorePhrases = [
    'isa pa',
    'isapa',
    'dagdagan pa',
    'dagdag pa',
    'more',
    'one more',
    'again',
    'ulitin pa',
    'pa',
    'sige pa',
    'tuloy pa',
  ];

  static const List<String> genericLessPhrases = [
    'bawasan pa',
    'bawas pa',
    'less',
    'babaan pa',
  ];

  static const List<String> biggerMorePhrases = [
    'lakihan mo pa',
    'lakihan pa',
    'palakihin pa',
    'mas malaki pa',
    'bigger',
    'larger',
  ];

  static const List<String> smallerMorePhrases = [
    'liitan mo pa',
    'liitan pa',
    'paliitin pa',
    'mas maliit pa',
    'smaller',
  ];

  static const List<String> louderMorePhrases = [
    'lakasan mo pa',
    'lakasan pa',
    'mas malakas pa',
    'louder',
  ];

  static const List<String> softerMorePhrases = [
    'hinaan mo pa',
    'hinaan pa',
    'mas mahina pa',
    'softer',
    'quieter',
  ];

  static const List<String> slowerMorePhrases = [
    'bagalan mo pa',
    'bagalan pa',
    'mas mabagal pa',
    'slower',
  ];

  static const List<String> fasterMorePhrases = [
    'bilisan mo pa',
    'bilisan pa',
    'mas mabilis pa',
    'faster',
  ];
}
