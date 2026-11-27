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
  static const String tabFeatures = 'Mga Gamit';
  static const String tabProfile = 'Profile';
  static const String setupTitle = 'Pagsisimula';
  static const String homeTitle = 'AlalAi';
  static const String libraryTitle = 'Library';
  static const String laiTitle = 'Lai';
  static const String featuresTitle = 'Mga Gamit';
  static const String featuresSubtitle = 'Pilin ang gusto ninyong gawin.';
  static const String profileTitle = 'Profile';
  static const String basahinTitle = 'Basahin';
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
  static const String greetMorning = 'Magandang umaga po,';
  static const String greetAfternoon = 'Magandang hapon po,';
  static const String greetEvening = 'Magandang gabi po,';
  static const String homeHeadline = 'Ano po ang maitutulong ko?';
  static const String replayHint = 'Ulitin ang huling sinabi';
  static const String nextReminder = 'Susunod na paalala';
  static const String noReminder = 'Wala pa pong paalala.';
  static const String todayPractice = 'Sanayin ngayon';
  static const String practiceDone = 'Tapos na po ang pagsasanay ngayon.';
  static const String practiceNotYet = 'Hindi pa po nagsasanay ngayon.';
  static const String medicinesToday = 'Mga gamot ngayon';

  // Features
  static const String basahinHint = 'Basahin nang malakas ang papel o text';
  static const String paalalaHint = 'Mga paalala sa gamot at petsa';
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
  static const String settingsText = 'Laki ng titik';
  static const String paliitin = 'Paliitin';
  static const String palakihin = 'Palakihin';
  static const String settingsVoice = 'Boses';
  static const String settingsVibration = 'Pag-vibrate';
  static const String settingsAutoSave = 'I-save agad ang sinasabi ko';
  static const String settingsAutoSaveHint =
      'Kapag naka-off, magtatanong muna si Lai bago mag-save.';
  static const String settingsOnlineAi = 'Gamitin ang online AI';
  static const String settingsOnlineAiHint =
      'Kapag naka-off, sa telepono lang gagana si Lai at Basahin.';
  static const String settingsPractice = 'Oras ng pagsasanay';
  static const String settingsFamilyPhone = 'Numero ng kapamilya';
  static const String settingsPrivacy = 'Kasunduan at Privacy';
  static const String burahinLahat = 'Burahin lahat';
  static const String version = 'Bersyon';
  static const String saveLabel = 'I-save';
  static const String naka = 'Naka-on';
  static const String hindiNaka = 'Naka-off';

  // Setup
  static const String stepOf = 'Hakbang';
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
  static const String ownPhone = 'Akin lang ang teleponong ito';
  static const String sharedPhone = 'May kasama akong gumagamit nito';
  static const String lockFingerprint = 'Fingerprint (may PIN din)';
  static const String lockPinOnly = 'PIN lang';
  static const String lockNote =
      'Ang Home, Lai at mga paalala ay hindi naka-lock, kaya hindi kayo '
      'mapipigilan ng nakalimutang PIN.';
  static const String setupReadingTitle = 'Pagbasa';
  static const String readingSample = 'Magandang araw po';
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
  static const String addMedicine = 'Idagdag ang gamot';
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
  static const String payagan = 'Payagan';
  static const String pinayagan = 'Pinayagan na';
  static const String hindiPinayagan = 'Hindi pa pinayagan';
  static const String buksanSettings = 'Buksan ang Settings';
  static const String permCamera = 'Camera';
  static const String permMicrophone = 'Mikropono';
  static const String permNotifications = 'Mga abiso (notification)';
  static const String permExactAlarms = 'Eksaktong oras ng paalala';
  static const String permFullScreen = 'Paalala sa buong screen';
  static const String permBattery = 'Huwag patayin ng battery saver';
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
  static const String laiStatus = 'Nakahanda · Filipino';
  static const String pressToSpeak = 'Pindutin para magsalita';
  static const String narinigKoPo = 'Narinig ko po:';
  static const String stopsWhenQuiet = 'Hihinto ako kapag tumahimik na kayo.';
  static const String phoneOnly = 'Sa phone lang binasa';
  static const String librarySubtitle = 'Sa phone lang ninyo naka-save.';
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
}
