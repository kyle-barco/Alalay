import 'package:intl/intl.dart';

import '../models/app_settings.dart';
import '../models/memory.dart';
import '../models/practice_item.dart';

/// All Filipino UI text (labels, buttons, titles) in one place.
///
/// Spoken replies live in `reply_templates.dart`.
abstract final class StringsFil {
  static const String appName = 'AlalAi';
  static const String assistantName = 'Lai';
  static const String appVersion = '1.0.0 (Sprint 1)';

  // Tabs and screen titles
  static const String tabHome = 'Home';
  static const String tabLibrary = 'Library';
  static const String tabLai = 'Lai';
  static const String tabFeatures = 'Gamit';
  static const String tabProfile = 'Profile';
  static const String setupTitle = 'Pagsisimula';
  static const String homeTitle = 'AlalAi';
  static const String libraryTitle = 'Library';
  static const String laiTitle = 'Lai';
  static const String featuresTitle = 'Mga Gamit';
  static const String featuresSubtitle = 'Piliin ang gusto ninyong gawin.';
  static const String featuresFooter =
      'Puwede ring sabihin: “Lai, buksan ang Paalala.”';
  static const String basahinLine = 'Kamera o larawan';
  static String remindersLeft(int n) =>
      n == 0 ? 'Wala nang paalala ngayong araw' : '$n pa ngayong araw';
  static const String profileTitle = 'Profile';
  static const String basahinTitle = 'Basahin';
  static const String medicineLabelTitle = 'Label ng gamot';
  static const String scannedNow = 'Na-scan ngayon';
  static const String larawan = 'Larawan';
  static const String binabasa = 'Binabasa';
  static const String binabasaPo = 'Binabasa po…';
  static const String sandaliLang = 'Sandali lang po.';
  static const String offlinePill = 'Sa phone lang binabasa · gumagana offline';
  static const String dateFoundLabel = 'May nakita po akong petsa';
  static const String dateFoundRow = 'May nakitang petsa';
  static const String dateAsk = 'Gusto ninyo po bang paalalahanan ko kayo?';
  static const String dateYes = 'Oo, paalalahanan ako';
  static const String dateNo = 'Huwag na po';
  // Pamilya
  static const String pamilyaUrgent = 'Ipaalam sa kapamilya kapag may babala';
  static const String pamilyaUrgentHint =
      'Bubuksan ang dialer para tawagan siya. Hindi tumatawag ang app nang mag-isa.';
  static const String pamilyaPhone = 'Numero ng kapamilya';
  static const String pamilyaPairingSoon =
      'Ang pagpapares at pagbabahagi ng mga paalala ay darating sa susunod na bersyon. Wala pang naipapadala sa kahit sino.';
  static const String pamilyaNoContact = 'Wala pang kapamilya';
  static const String pamilyaAddInSettings = 'Idagdag sa Settings';
  // Paalala list and Kasaysayan (PaalalaList, LibHistory in the refs)
  static const String reminderListHeading = 'Mga paalala';
  static const String tabNgayon = 'Ngayon';
  static const String tabGamot = 'Gamot';
  static const String tabPetsa = 'Mga petsa';
  static const String listToday = 'Ngayong araw';
  static const String listMedicines = 'Mga gamot';
  static const String listDates = 'Mga petsa';
  static const String emptyToday = 'Walang paalala ngayong araw.';
  static const String emptyDates = 'Wala pang paparating na petsa.';
  static const String emptyMedicines = 'Wala pang gamot na naitala.';
  static const String pillLater = 'Mamaya';
  static const String pillNotYet = 'Hindi pa';
  static const String pillMissed = 'Hindi nasagot';
  static const String pillExpired = 'Lipas na';
  static const String pillAnswered = 'Oo';
  static const String addedBySenior = 'Kayo ang nagdagdag';
  static const String addedByFamily = 'Idinagdag ng pamilya';
  static const String kasaysayan = 'Kasaysayan';
  static const String kasaysayanSubtitle =
      'Mga sagot sa paalala at mga babalang naipadala.';
  static const String tabPaalala = 'Paalala';
  static const String tabBabala = 'Babala';
  static const String tabNaScan = 'Na-scan';
  static const String emptyHistory = 'Wala pang naitala.';
  static const String emptyAlerts = 'Wala pang naipadalang babala.';
  static const String emptyScans =
      'Hindi itinatago ang mga na-scan na larawan. Ang itinala lang ninyo ay nasa Library.';
  static const String missedNote =
      'Ang Hindi nasagot ay paalalang walang sagot pagkatapos ng 3 beses.';

  /// "Oo · 8:05".
  static String answeredPill(DateTime at) =>
      '$pillAnswered · ${clockLabel(at)}';

  /// "Nob 22": the day of an older reminder.
  static String shortDate(DateTime d) =>
      '${_monthsShort[d.month - 1]} ${d.day}';
  // Sanayin (PracticeStart, PracticeQ, PracticeDone in the refs)
  static const String practiceHeading = 'Magsanay po tayo sandali?';
  static const String practiceListTitle = 'Mga itatanong ngayon';
  static const String practiceNext = 'Susunod na pagsasanay';
  static const String backHome = 'Bumalik sa Home';
  static const String practiceNoScore =
      'Walang grado ang pagsasanay. Ang mga nakalimutan ay itatanong ulit '
      'nang mas madalas.';
  static const String practiceMissTitle = 'Ayos lang po.';
  static const String practiceRightTitle = 'Tama po! Magaling.';

  static String practiceIntro(int questions, int minutes) =>
      '$questions maikling tanong · mga $minutes minuto';

  static String questionOf(int n, int total) => 'Tanong $n sa $total';

  static String practiceThanks(String name) =>
      name.trim().isEmpty ? 'Salamat po!' : 'Salamat po, ${name.trim()}!';

  /// Topic of an upcoming question: (title, hint).
  static (String, String) practiceTopic(PracticeSource source) =>
      switch (source) {
        PracticeSource.medicine => (
          'Tungkol sa gamot ninyo',
          'Oras at ilang araw pa',
        ),
        PracticeSource.reminder => (
          'Tungkol sa darating na petsa',
          'Hal. balik sa doktor',
        ),
        PracticeSource.memory => (
          'Tungkol sa itinala ninyo kay Lai',
          'Hal. kung saan nakatago ang gamit',
        ),
      };
  static const String sinasabiNangMalakas = 'Sinasabi nang malakas';

  static String alertFootnote(int minutes) =>
      'Puwede ring sabihin ang sagot. Uulit ito pagkalipas ng $minutes '
      'minuto kung walang sagot.';

  static String homeCheckNote(DateTime t) =>
      'Ang “Oo” ay itatala bilang home check, ${clockLabel(t)}.';
  static const String dateExplain =
      'Ipapaalala ko sa gabi bago, at sa umaga mismo ng petsa.';
  static const String textSmaller = 'Paliitin ang letra';
  static const String textBigger = 'Palakihin ang letra';

  /// "Na-scan ngayon, 9:40 AM".
  static String scannedAt(DateTime t) => '$scannedNow, ${clockLabel(t)}';
  static const String paalalaTitle = 'Paalala';
  static const String sanayinTitle = 'Sanayin';
  static const String pamilyaTitle = 'Pamilya';
  static const String researcherTitle = 'Para sa Mananaliksik';

  // Home
  static const String anoIto = 'Ano ito?';
  static const String anoItoHint = 'Basahin ito';
  static const String magsalita = 'Magsalita';
  static const String kausapinSiLai = 'Kausapin si Lai';
  static const String kausapinHint = kausapinSiLai;
  static const String greetMorning = 'Magandang umaga';
  static const String greetAfternoon = 'Magandang hapon';
  static const String greetEvening = 'Magandang gabi';
  static const String homeHeadline = 'Ano po ang maitutulong ko?';
  static const String replayHint = 'Ulitin ang huling sinabi';
  static const String nextReminder = 'Susunod na paalala';
  static const String noReminder = 'Wala pa pong paalala.';
  static const String todayPractice = 'Sanayin ngayon';
  static const String practiceDone = 'Tapos na po ang pagsasanay ngayon.';
  static const String practiceNotYet = 'Hindi pa po nagsasanay ngayon.';
  static const String medicinesToday = 'Mga gamot ngayon';
  static String practiceQuestions(int n) => '$n tanong';
  static String practiceMinutes(int m) => 'Mga $m minuto';

  // Home setup card ("Ihanda ang AlalAi"), one task at a time
  static const String setupTasksTitle = 'Ihanda ang AlalAi';

  /// "Ihanda ang AlalAi · 1 sa 4".
  static String setupTasksLabel(int n, int total) =>
      '$setupTasksTitle · $n sa $total';
  static const String taskMedicinesHeadline = 'Idagdag ang inyong gamot';
  static const String taskMedicinesSub =
      'Para maipaalala ko po ang oras ng pag-inom.';
  static const String taskFamilyHeadline = 'Ilagay ang numero ng kapamilya';
  static const String taskFamilySub = 'Para matawagan sila sa isang pindot.';
  static const String taskPracticeHeadline = 'Pumili ng oras ng pagsasanay';
  static const String taskPracticeSub = '2 o 3 maikling tanong araw-araw.';
  static const String taskPhoneLockHeadline = 'Ingatan ang inyong phone';
  static const String taskPhoneLockSub = 'Kung may kahati kayo sa phone.';
  static const String noFamilyToAdd = 'Wala po akong ilalagay';

  static const List<String> _monthsShort = [
    'Ene',
    'Peb',
    'Mar',
    'Abr',
    'May',
    'Hun',
    'Hul',
    'Ago',
    'Set',
    'Okt',
    'Nob',
    'Dis',
  ];

  /// "Mamayang 8:00 PM", "Bukas, 8:00 AM" or "Nob 30, 8:00 AM".
  static String upcomingLabel(DateTime due, DateTime now) {
    final t = DateFormat('h:mm a').format(due);
    final days = DateTime(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    if (days <= 0) return 'Mamayang $t';
    if (days == 1) return 'Bukas, $t';
    return '${_monthsShort[due.month - 1]} ${due.day}, $t';
  }

  // Features
  static const String basahinHint = 'Bill, gamot, abiso, o text';
  static const String paalalaHint = 'Gamot, petsa, at home checks';
  static const String sanayinHint = 'Maikling pagsasanay sa pag-alala';
  static const String hindiKoMaalala = 'Hindi ko po maalala';
  static const String mamayaNaLang = 'Mamaya na lang';
  static const String typeAnswer = 'O i-type po ang sagot';
  static const String sendAnswer = 'Ipadala';
  static const String pamilyaHint = 'Ulat at mensahe sa isang kapamilya';
  static const String comingSprint2 = 'Darating sa susunod na bersyon';

  // Shared buttons
  static const String oo = 'Oo';
  static const String hindi = 'Hindi';
  static const String hindiPa = 'Hindi pa';
  static const String mamayaNa = 'Mamaya na';
  static const String ulitin = 'Ulitin';
  static const String masMabagal = 'Mas mabagal';

  // Lai's caption card: a tap does one thing, the hint line says which.
  static const String captionTapSlower = 'I-tap para bumagal';
  static const String captionTapStop = 'I-tap para huminto';
  static const String captionTapRepeat = 'I-tap para ulitin';
  static const String huminto = 'Huminto';
  static const String captionDragHint =
      'Hilahin pababa para isara, pataas para buksan ang chat.';
  static const String laiButtonHint =
      'Pindutin para magsalita. Pindutin nang matagal para buksan ang chat.';
  static const String tigil = 'Tigil';
  static const String magtanong = 'Magtanong';
  static const String iSaveIto = 'I-save ito';
  static const String mali = 'Mali';
  static const String kanselahin = 'Kanselahin';
  static const String bumalik = 'Bumalik';
  static const String ituloy = 'Ituloy';
  static const String iEdit = 'Baguhin';
  static const String burahin = 'Burahin';
  static const String itala = 'Itala';
  static const String tawaganAngPamilya = 'Tawagan ang pamilya';
  static const String tawag911 = '911';
  static const String isara = 'Isara';
  static const String noFamilyPhone =
      'Wala pang numero ng kapamilya. Idagdag ito sa Profile.';

  // Memory categories (Library headings)
  static const String catItemLocation = 'Kinalalagyan ng gamit';
  static const String catHomeCheck = 'Bahay';
  static const String catMedicineLog = 'Gamot na nainom';
  static const String catConversationNote = 'Mga sinabi';
  static const String catPersonalInfo = 'Personal na impormasyon';
  static const String catDocument = 'Mga dokumento';
  static const String libraryMedicines = 'Mga iskedyul ng gamot';
  static const String editMemory = 'Baguhin ang naitala';
  static const String fieldItem = 'Ano';
  static const String fieldPlace = 'Saan';
  static const String fieldContent = 'Detalye';
  static const String savedOn = 'Naitala';

  // Lock (shared phones)
  static const String lockedTitle = 'Naka-lock';
  static const String unlockFingerprint = 'Gamitin ang fingerprint';
  static const String unlockPin = 'Ilagay ang PIN';
  static const String pinLabel = 'PIN (4 na numero)';
  static const String pinAgainLabel = 'Ulitin ang PIN';
  static const String buksan = 'Buksan';

  // Basahin
  static const String basahinCapture = 'Basahin';
  static const String gallery = 'Mula sa Gallery';
  static const String ilaw = 'Ilaw';
  static const String scanAgain = 'Kumuha ulit';
  static const String reading = 'Binabasa...';
  static const String typeQuestion = 'O isulat ang tanong';
  static const String ask = 'Itanong';
  static const String speakQuestion = 'Magsalita';
  static const String paalalahanan = 'Paalalahanan ako';
  static const String noCamera = 'Walang camera. Gamitin ang Gallery.';

  // Profile and settings
  static const String settingsText = 'Laki ng letra';
  static const String paliitin = 'Paliitin';
  static const String palakihin = 'Palakihin';
  static const String settingsVoice = 'Boses';
  static const String settingsVibration = 'Vibrate sa bawat sagot';
  static const String settingsAutoSave = 'Itala agad ang sinasabi ko';
  static const String settingsAutoSaveHint =
      'Kapag naka-off, magtatanong muna si Lai bago mag-save.';
  static const String settingsOnlineAi = 'Gamitin ang online AI';
  static const String settingsOnlineAiHint =
      'Kapag naka-off, sa telepono lang gagana si Lai at Basahin.';
  static const String offlineModelTitle = 'Offline na Lai';
  static const String offlineModelHint =
      'I-download nang isang beses para masagot ni Lai ang mga tanong kahit '
      'walang internet. Mas mabuting Wi-Fi ang gamitin.';
  static String offlineModelSize(int megabytes) => 'Mga $megabytes MB';
  static const String offlineModelDownload = 'I-download';
  static const String offlineModelCancel = 'Ihinto';
  static const String offlineModelReady = 'Handa na po';
  static const String offlineModelRemove = 'Burahin ang model';
  static const String offlineModelRemoveQuestion =
      'Buburahin ko po ang offline na Lai sa telepono. Tama po ba?';
  static const String offlineModelFailed =
      'Hindi po natapos ang pag-download. Subukan po ulit.';
  static const String settingsPractice = 'Oras ng pagsasanay';
  static const String settingsFamilyPhone = 'Numero ng kapamilya';
  static const String settingsPrivacy = 'Kasunduan at Privacy';
  static const String settingsHeading = 'Mga setting';
  static const String settingsAll = 'Lahat ng setting';
  static const String settingsVoiceName = 'Boses ni Lai';
  static const String settingsVoiceSpeed = 'Bilis ng boses';
  static const String settingsVoiceTone = 'Tono ng boses';
  static const String settingsLock = 'Lock ng Library';

  /// "Itsura ng app" (Settings-Light, Profile-Light).
  static const String settingsTheme = 'Itsura ng app';
  static const List<String> themeNames = ['Sistema', 'Maliwanag', 'Madilim'];
  static const String themeHint = 'Madilim: mas madali sa mata sa gabi.';
  static String themeLabel(AppThemeMode m) => switch (m) {
    AppThemeMode.system => 'Sundin ang phone',
    AppThemeMode.light => 'Maliwanag',
    AppThemeMode.dark => 'Madilim',
  };
  static const String settingsTerms = 'Terms at Privacy';
  static const String settingsTermsHint = 'Mababasa ang buong kasunduan';
  static const String settingsVibrationHint =
      'Iba-iba ang ugong ng gamot, petsa at home check.';
  static const String familyNone = 'Wala pang kapamilya';
  static const String lockValueNone = 'Walang lock';
  static const String lockValueFingerprint = 'Fingerprint';
  static const String lockValuePin = '4-digit na PIN';

  /// Text sizes 1 to 3 (`AppSettings.textPresets`), smallest first.
  static const List<String> textPresetNames = [
    'Maliit',
    'Katamtaman',
    'Malaki',
  ];
  static const List<String> rateNames = ['Mabagal', 'Katamtaman', 'Mabilis'];
  static const List<String> pitchNames = ['Mababa', 'Katamtaman', 'Mataas'];
  static const List<String> toneSentence = [
    'mababang tono',
    'katamtamang tono',
    'mataas na tono',
  ];

  /// "Naka-pares kay Ana" or "Wala pang kapamilya".
  static String pairedWith(String? name) =>
      name == null || name.isEmpty ? familyNone : 'Naka-pares kay $name';

  static String lockLabel(LockMethod m) => switch (m) {
    LockMethod.none => lockValueNone,
    LockMethod.fingerprint => lockValueFingerprint,
    LockMethod.pin => lockValuePin,
  };

  /// Two letters for the initials disc ("Rosa Mendoza" gives "RM").
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts.take(2).map((p) => p[0].toUpperCase()).join();
  }

  static const String burahinLahat = 'Burahin lahat';
  static const String version = 'Bersyon';
  static const String saveLabel = 'I-save';
  static const String naka = 'Naka-on';
  static const String hindiNaka = 'Naka-off';

  // Setup
  static const String stepOf = 'Hakbang';
  // Setup headings and buttons, worded as in the design refs.
  static const String setupHeadPhone =
      'Kayo lang po ba ang gumagamit ng phone?';
  static const String setupHeadReading = 'Alin po ang pinakamalinaw?';
  static const String setupHeadListening = 'Malinaw po ba ang boses?';
  static const String setupHeadMedicines =
      'Umiinom po ba kayo ng gamot araw-araw?';
  static const String setupHeadPractice = 'Kailan po tayo magsasanay?';
  static const String setupHeadFamily = 'Ipares sa kapamilya?';
  static const String setupHeadReady = 'Ihanda natin ang phone';
  static const String setupHeadTerms = 'Ang kasunduan';
  static const String setupSubPractice = '2 o 3 maikling tanong araw-araw.';
  static const String setupSubFamily =
      'Opsyonal. Kayo ang pipili ng ibabahagi.';
  static const String setupSubReady = '2 na lang po ang kailangan';
  static const String setupSubPermissions =
      'Para gumana ang paalala, camera at mikropono.';
  static const String setupHeadDownloads = 'Ihanda ang boses at pananalita';
  static const String setupSubDownloads =
      'Maaari ring i-download si Lai para sa walang internet.';
  static const String setupTagline = 'Katuwang sa pag-alala';
  static const String ctaNext = 'Susunod';

  /// Forward button on the first (welcome / Wika) screen only.
  static const String ctaContinue = 'Magpatuloy';
  static const String ctaClear = 'Malinaw na po';
  static const String ctaAgree = 'Sumasang-ayon po ako';
  static const String ctaHome = 'Pumunta sa Home';
  static const String consentCheck = 'Naintindihan ko at sumasang-ayon po ako.';
  // Setup bodies (refs: SetupPhone, SetupListen, SetupMeds, SetupMedSched, ...)
  static const String sharedPhoneHint = 'Ila-lock ang inyong mga alaala';
  static const String lockFingerprintHint = 'Idikit lang ang daliri';
  static const String yesTakeMeds = 'Oo, umiinom po ako';
  static const String forWhat = 'Para saan?';
  static const String whatTime = 'Anong oras?';
  static const String howLong = 'Hanggang kailan?';
  static const String continuous = 'Tuloy-tuloy';
  static const String withEndDay = 'May huling araw';
  static const List<String> purposeChips = [
    'Altapresyon',
    'Diabetes',
    'Vitamins',
    'Ubo',
    'Iba pa',
  ];
  static const List<String> slotNames = ['Umaga', 'Tanghali', 'Hapon', 'Gabi'];
  static const String pakinggangBoses = 'Pakinggan ang boses';
  static const String volumeLabel = 'Lakas';
  static const String practiceMorning = 'Umaga';
  static const String practiceAfternoon = 'Hapon';
  static const String practiceEvening = 'Gabi';
  static const String familyPhoneLabel = 'Mobile number ng kapamilya';
  static const String termsLocal =
      'Sa phone lang naka-save ang inyong mga alaala.';
  static const String termsMasked =
      'Tinatakpan ang pangalan at numero bago ipadala sa AI.';
  static const String termsNotDoctor =
      'Hindi ito doktor, at hindi emergency service.';
  static const String termsQuiz = 'Saan naka-save ang inyong mga alaala?';
  static const String quizPhone = 'Sa phone ko';
  static const String quizInternet = 'Sa internet';
  static const String quizRight =
      'Tama po. Nasa phone lang ninyo ang mga alaala.';
  static const String quizWrong =
      'Hindi po. Nasa phone lang ninyo ang mga alaala; hindi ito iniimbak sa internet.';
  static const String termsReadAll = 'Basahin ang buong kasunduan';
  static const String doneBubble =
      'Ako po si Lai. Pindutin lang ang Magsalita para kausapin ako.';
  static const String doneTryLabel = 'Subukan ninyong sabihin';
  static const String doneTryPhrase =
      'Tandaan mo, nasa ibabaw ng ref ang salamin ko.';
  static const String readyDone =
      'Handa na ang boses, mikropono, camera at text';

  /// "Handa na po, Lola Rosa!" (or without the name).
  static String setupReadyFor(String name) =>
      name.trim().isEmpty ? 'Handa na po!' : 'Handa na po, ${name.trim()}!';

  /// "Hakbang 3 sa 5".
  static String stepLabel(int n, int total) => '$stepOf $n sa $total';
  static const String setupLanguageTitle = 'Wika';
  static const String langFilipino = 'Filipino';
  static const String langEnglish = 'English';
  static const String englishNote =
      'Paalala: sa ngayon, Filipino pa ang karamihan ng nakasulat sa app.';
  static const String setupConsentTitle = 'Kasunduan';
  static const String consentAgree = 'Sumasang-ayon po ako';
  static const String consentBody = '''Ang AlalAi ay isang app. Si Lai ay hindi tao at hindi doktor. Hindi ito medical device.

• Binabasa nito nang malakas ang papel, gamot at text, tinatandaan ang mga sinasabi ninyo, at nagpapaalala sa tamang oras.
• Lahat ng naitala ay nasa teleponong ito lang, naka-encrypt.
• Hindi itinatabi ang inyong boses. Hindi ipinapadala ang mga litrato.
• Kapag may internet, ang ilang tanong ay ipinapadala bilang text sa libreng AI ng Google (Gemini). Bago ipadala, tinatakpan ang mga pangalan, numero ng telepono, account number, address at email. Maaaring gamitin ng Google ang text na ito para pagbutihin ang kanilang serbisyo, mabasa ito ng kanilang tauhan, at maproseso ito sa labas ng Pilipinas. Maaari ninyong patayin ang "Gamitin ang online AI".
• Ang pagkilala sa boses ng telepono ay serbisyo rin ng Google.
• Opsyonal ang Ulat sa Pamilya: kailangan ang pahintulot ninyong dalawa, ang mga piniling bagay lang ang ibinabahagi, at binubura ito pagkalipas ng 30 araw. Ang Urgent Alert ay SMS sa isang kapamilya; hindi ito emergency service at maaaring maantala.
• Hindi nagbibigay ang AlalAi ng payo tungkol sa gamot o sakit.
• May karapatan kayo sa ilalim ng Data Privacy Act. Maaari ninyong burahin ang lahat anumang oras sa Profile > Burahin lahat.''';
  static const String consentFormNote =
      'Gamitin ang opisyal na consent form ng pag-aaral kasabay nito.';
  static const String setupPhoneTitle = 'Telepono';
  static const String ownPhone = 'Ako lang po';
  static const String sharedPhone = 'May kahati po';
  static const String lockFingerprint = 'Fingerprint (may PIN din)';
  static const String lockNote =
      'Ang Home, Lai at mga paalala ay hindi naka-lock, kaya hindi kayo '
      'mapipigilan ng nakalimutang PIN.';
  static const String setupReadingTitle = 'Pagbasa';
  static const String readingSample = 'Nobyembre 30';
  static const String setupListeningTitle = 'Pakikinig';
  static const String pakinggan = 'Pakinggan';
  static const String lakas = 'Lakas';
  static const String bilis = 'Bilis';
  static const String tono = 'Tono';
  static const String lakasan = 'Lakasan';
  static const String hinaan = 'Hinaan';
  static const String bilisan = 'Bilisan';
  static const String bagalan = 'Bagalan';
  static const String taasan = 'Taasan';
  static const String babaan = 'Babaan';
  static const String setupVoiceTitle = 'Boses at Pananalita';
  static const String suriin = 'Suriin';
  static const String subukanMagsalita = 'Subukan magsalita';
  static const String nakikinig = 'Nakikinig po...';
  static const String filipinoVoice = 'Filipinong boses (pagbasa nang malakas)';
  static const String filipinoRecognizer = 'Pagkilala sa Filipinong pananalita';
  static const String offlinePack = 'Offline na Filipinong pananalita';
  static const String meron = 'Mayroon';
  static const String wala = 'Wala';
  static const String hindiPaAlam = 'Hindi pa alam';
  static const String voiceMissingHelp =
      'Kung Wala: buksan ang Settings ng telepono > System > Wika > '
      'Text-to-speech o Voice input, at i-download ang Filipino.';
  static const String setupMedicinesTitle = 'Mga Gamot';
  static const String medicineName = 'Pangalan o para saan';
  static const String medicineNameHint = 'Hal. Gamot sa presyon (walang dose)';
  static const String medicineNameSuggested = 'Mungkahi ni Lai';
  static const String addTime = 'Magdagdag ng oras';
  static const String medicineDays = 'Ilang araw?';
  static const String medicineDaysHint = 'Hal. 7';
  static const String maintenance = 'Walang katapusan (maintenance)';
  static const String addMedicine = 'I-save';
  static const String noMedicinesYet = 'Wala pang gamot na nailagay.';
  static const String walaAkongGamot = 'Wala akong gamot';
  static const String removeTime = 'Alisin ang oras';
  static const String removeMedicine = 'Alisin ang gamot';
  static const String daysSuffix = 'araw';
  static const String hanggang = 'hanggang';
  static const String setupPracticeTitle = 'Sanayin';
  static const String practiceTime = 'Oras ng pagsasanay';
  static const String changeTime = 'Palitan ang oras';
  static const String setupFamilyTitle = 'Pamilya';
  static const String familyPhone = 'Numero ng kapamilya (opsyonal)';
  static const String familyPhoneHint = 'Hal. 0917 123 4567';
  static const String familyName = 'Pangalan ng kapamilya (opsyonal)';
  static const String yourName = 'Pangalan ninyo (opsyonal)';
  static const String namesNote =
      'Ang mga pangalang ito ay tinatakpan bago may maipadala sa online AI.';
  static const String familyPairingLater =
      'Ang pagkonekta sa telepono ng kapamilya ay nasa Pamilya sa susunod na '
      'bersyon.';
  static const String setupPermissionsTitle = 'Mga Pahintulot';
  static const String buksanSettings = 'Buksan ang Settings';
  static const String opsyonal = 'Opsyonal';
  static const String permCamera = 'Camera';
  static const String permMicrophone = 'Mikropono';
  static const String permNotifications = 'Abiso';
  static const String permExactAlarms = 'Eksaktong oras';
  static const String permFullScreen = 'Buong screen';
  static const String permBattery = 'Battery saver';
  static const String permCameraWhy = 'Para mabasa ang papel at gamot.';
  static const String permMicrophoneWhy = 'Para marinig ko kayo.';
  static const String permNotificationsWhy = 'Para sa paalala ng gamot.';
  static const String permExactAlarmsWhy = 'Para tumunog sa tamang oras.';
  static const String permFullScreenWhy = 'Para makita agad ang paalala.';
  static const String permBatteryWhy = 'Para hindi mapatay ang paalala.';
  static const String batteryBrandHelp =
      'Sa ilang telepono (hal. Oppo, Vivo, Xiaomi, Realme, Samsung), buksan '
      'din ang Settings > Battery > AlalAi at piliin ang "Allow background '
      'activity" o "No restrictions".';
  static const String setupDoneTitle = 'Handa na';
  static const String simulan = 'Simulan';
  static const String consentMissing = 'Kailangan pa ang pahintulot.';
  static const String summaryMedicines = 'Mga gamot';
  static const String summaryPractice = 'Oras ng pagsasanay';
  static const String summaryFamily = 'Kapamilya';
  static const String summaryPhone = 'Telepono';

  // Placeholders while a module is still being built
  static const String comingSoon =
      'Ginagawa pa po ang bahaging ito. Darating ito sa susunod na bersyon.';

  // Startup error
  static const String startupError =
      'May problema po sa pagbukas ng AlalAi. Pakisara at pakibuksan ulit.';

  // Redesign (assets/design-reference)
  static const String speakingAloud = 'Binabasa nang malakas';
  static const String laiStatusOnline = 'Online · Filipino';
  static const String laiStatusOffline = 'Offline · Filipino';
  static const String laiStatusNoAi = 'Walang online AI · Filipino';
  static const String offlineAnswerTag = 'Offline na sagot';
  static const String subukanUlit = 'Subukan ulit';
  static const String laiThinking = 'Nag-iisip po si Lai';
  static const String typeMessageHint = 'Mag-type dito';
  static const String bagongUsapan = 'Bagong usapan';

  // ---- Lai history (lai-sessions) ----
  static const String laiHistory = 'Mga usapan';
  static const String kamakailan = 'Kamakailan';
  static const String nakaPin = 'Naka-pin';
  static const String nakaArchive = 'Naka-archive';
  static const String iPin = 'I-pin';
  static const String alisinSaPin = 'Alisin sa pin';
  static const String palitanAngPangalan = 'Palitan ang pangalan';
  static const String iArchive = 'I-archive';
  static const String ibalik = 'Ibalik';
  static const String bagongPangalan = 'Bagong pangalan';

  /// "Naka-archive (3)", the folded section at the bottom of the panel.
  static String archivedCount(int n) => '$nakaArchive ($n)';
  static const String abiso = 'Abiso';
  static const String moreActions = 'Iba pang gagawin';

  /// The senior's chat entry for a photo sent to Lai (its text is not kept).
  static const String photoSent = 'Nagpadala ng larawan';
  static const String takePhoto = 'Kumuha ng litrato';
  static const String pickPhoto = 'Pumili ng larawan';
  static const String openInBasahin = 'Buksan sa Basahin';

  // The empty Lai chat: a greeting and things to try.
  static const String laiTryLabel = 'Maaari ninyong subukan';
  static const String suggestFind = 'Nasaan ang salamin ko?';
  static const String suggestToday = 'Ano ang mga paalala ko ngayon?';
  static const String suggestRemember = 'Ipatanda ang isang bagay';
  static const String rememberStart = 'Tandaan mo, ';
  static const String suggestRead = 'Basahin ang isang papel';
  static const String attachPhoto = 'Magpadala ng larawan';
  static const String emptyUsapan = 'Wala pa pong nakaraang usapan.';
  static const String historyFailed =
      'Hindi mabuksan ang mga nakaraang usapan ngayon.';
  static const String openNow = 'Bukas ngayon';
  static const String burahinUsapan = 'Burahin ang usapan';

  /// "Ngayon, 8:15 AM", "Kahapon, 3:00 PM" or "Nob 21, 9:00 AM".
  static String dayTime(DateTime t, DateTime now) =>
      '${dayLabel(t, now)}, ${clockLabel(t)}';

  /// "12 mensahe" under a history row.
  static String messageCount(int n) => '$n mensahe';
  static const String laiGuardNote =
      'Hindi ako nagbibigay ng diagnosis o payo sa gamot.';
  static const String taposNa = 'Tapos na';
  static const String naSaveSaPhone = 'Na-save sa phone';

  /// Small time under a chat bubble ("11:05 AM").
  static String clockLabel(DateTime t) => DateFormat('h:mm a').format(t);

  /// Date pill at the top of the chat ("Ngayon, 8:15 AM").
  static String todayAt(DateTime t) => 'Ngayon, ${clockLabel(t)}';

  /// Saved-card subtitle ("Na-save sa phone · 8:15 AM").
  static String savedAt(DateTime t) => '$naSaveSaPhone · ${clockLabel(t)}';

  /// Title of the saved card under Lai's reply (LaiSaved).
  static String savedCardTitle(MemoryCategory c) => switch (c) {
    MemoryCategory.itemLocation => 'Lokasyon ng gamit',
    MemoryCategory.homeCheck => 'Home check',
    MemoryCategory.medicineLog => 'Gamot na nainom',
    MemoryCategory.conversationNote => 'Sinabi sa usapan',
    MemoryCategory.personalInfo => 'Personal na impormasyon',
    MemoryCategory.document => 'Dokumento',
  };
  static const String pressToSpeak = 'Pindutin para magsalita';
  static const String narinigKoPo = 'Narinig ko po:';
  static const String stopsWhenQuiet = 'Hihinto ako kapag tumahimik na kayo.';
  static const String phoneOnly = 'Sa phone lang binasa';
  static const String librarySubtitle = 'Sa phone lang ninyo naka-save.';
  static const String searchHint = 'Hanapin ang itinala';
  static const String noSearchMatch = 'Walang tugma sa hinanap ninyo.';
  static const String memoryTitle = 'Alaala';
  static const String fieldWhere = 'Nasaan';
  static const String fieldType = 'Uri';
  static const String burahinIto = 'Burahin ito';
  static const String searchByVoice = 'Hanapin gamit ang boses';
  static const String lockNow = 'I-lock ang Library';
  static const String chipGamot = 'Gamot';
  static const String itemsNotShared =
      'Hindi kailanman ibinabahagi sa pamilya ang lokasyon ng gamit.';

  /// "Ngayon", "Kahapon" or "Nob 21": the day heading in the Library.
  static String dayLabel(DateTime d, DateTime now) {
    final days = DateTime(
      now.year,
      now.month,
      now.day,
    ).difference(DateTime(d.year, d.month, d.day)).inDays;
    if (days <= 0) return 'Ngayon';
    if (days == 1) return 'Kahapon';
    return '${_monthsShort[d.month - 1]} ${d.day}';
  }

  /// Short chip label for a Library filter; null is "Lahat".
  static String chipLabel(MemoryCategory? c) => switch (c) {
    null => 'Lahat',
    MemoryCategory.itemLocation => 'Gamit',
    MemoryCategory.homeCheck => 'Bahay',
    MemoryCategory.medicineLog => 'Gamot',
    MemoryCategory.conversationNote => 'Usapan',
    MemoryCategory.personalInfo => 'Personal',
    MemoryCategory.document => 'Dokumento',
  };
  static const String lockSubtitle =
      'Kayo lang ang makakakita ng inyong mga alaala.';
  static const String alertMedicine = 'PAALALA SA GAMOT';
  static const String alertAppointment = 'PAALALA SA PETSA';
  static const String alertBill = 'PAALALA SA BAYARIN';
  static const String alertHomeCheck = 'HOME CHECK';
  static const String alertCustom = 'PAALALA';
  static const String babala = 'Babala';
  static const String sanayinSubtitle = '3 maikling tanong · mga 2 minuto';
  static const String tanongNgSa = 'Tanong';

  // Pakinggan (CH-13): continuous caption mode.
  static const String pakingganTitle = 'Pakinggan';
  static const String pakingganSubtitle =
      'Malaking teksto habang nagsasalita ang kausap';
  static const String pakingganHint =
      'Pindutin ang Simulan para makita ang sinasabi ng kausap.';
  static const String pakingganPause = 'Ihinto muna';
  static const String pakingganResume = 'Ituloy';
  static const String pakingganClear = 'Burahin';
  static const String pakingganSaved = 'Nai-save na po ang usapan.';
  static const String pakingganNothingToSave =
      'Wala pa pong naisulat na usapan.';
  static const String pakingganDoseBlocked =
      'Hindi po puwedeng i-save ang usapan na may dose ng gamot.';

  // Scam & Fraud Shield (BA-11).
  static const String scamWarningTitle = 'Babala: Posibleng Scam';
  static const String scamWarningBody =
      'May nakita pong kahina-hinalang mensahe (PIN/OTP, link, o premyo). '
      'Huwag po ibigay ang inyong impormasyon.';
  static const String scamDismiss = 'Huwag basahin';
  static const String scamProceed = 'Basahin pa rin';

  // Sanayin: scaffolded hints on misses.
  static const String sanayinHintTitle = 'Gabay (Kategorya)';
  static const String sanayinRevealAnswer = 'Ipakita ang sagot';

  // Header screen-reader speaker button.
  static const String readScreen = 'Basahin ang screen';
  static const String stopReadingScreen = 'Itigil ang pagbasa';
  
  // Basahin: important information recognition (dates, phones, amounts, locations).
  static const String infoDatesTitle = 'Mga Petsa';
  static const String infoPhonesTitle = 'Mga Numero ng Telepono';
  static const String infoAmountsTitle = 'Mga Halaga / Presyo';
  static const String infoLocationsTitle = 'Mga Lugar / Address';
  static const String infoSaveAction = 'I-save';
  static const String infoRemindAction = 'Ipaalala';

  // Custom time picker sheet (medicine & practice schedules).
  static const String timePickerTitle = 'Oras';
  static const String timePickerHourLabel = 'Oras (1–12)';
  static const String timePickerMinuteLabel = 'Minuto (00–59)';
  static const String timePickerPeriodLabel = 'Umaga o Hapon';
  static const String timePickerAm = 'Umaga (AM)';
  static const String timePickerPm = 'Hapon / Gabi (PM)';
  static const String timePickerAmShort = 'AM';
  static const String timePickerPmShort = 'PM';
  static const String timePickerDecrease = 'Bawasan';
  static const String timePickerIncrease = 'Dagdagan';
}
