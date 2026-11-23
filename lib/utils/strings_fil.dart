/// All Filipino UI text (labels, buttons, titles) in one place.
///
/// Spoken replies live in `reply_templates.dart`.
abstract final class StringsFil {
  static const String appName = 'Alalay';

  // Screen titles
  static const String setupTitle = 'Pagsisimula';
  static const String homeTitle = 'Alalay';
  static const String basahinTitle = 'Basahin';
  static const String usapanTitle = 'Usapan';
  static const String mgaAlaalaTitle = 'Mga Alaala';
  static const String paalalaTitle = 'Paalala';
  static const String sanayinTitle = 'Sanayin';
  static const String settingsTitle = 'Mga Setting';
  static const String researcherTitle = 'Para sa Mananaliksik';

  // Home
  static const String anoIto = 'Ano ito?';
  static const String anoItoHint = 'Ipabasa ang papel, gamot o text';
  static const String magsalita = 'Magsalita';
  static const String magsalitaHint = 'Magtanong o magpatanda';
  static const String nextReminder = 'Susunod na paalala';
  static const String noReminder = 'Wala pa pong paalala.';
  static const String todayPractice = 'Sanayin ngayon';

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
  static const String kanselahin = 'Kanselahin';
  static const String bumalik = 'Bumalik';
  static const String ituloy = 'Ituloy';
  static const String iEdit = 'Baguhin';
  static const String burahin = 'Burahin';
  static const String tawaganAngPamilya = 'Tawagan ang pamilya';
  static const String tawag911 = '911';

  // Memory categories (Mga Alaala headings)
  static const String catItemLocation = 'Kinalalagyan ng gamit';
  static const String catHomeCheck = 'Bahay';
  static const String catMedicineLog = 'Gamot na nainom';
  static const String catConversationNote = 'Mga sinabi';
  static const String catPersonalInfo = 'Personal na impormasyon';
  static const String catDocument = 'Mga dokumento';

  // Setup
  static const String stepOf = 'Hakbang';
  static const String setupLanguageTitle = 'Wika';
  static const String langFilipino = 'Filipino';
  static const String langEnglish = 'English';
  static const String englishNote =
      'Paalala: sa ngayon, Filipino pa ang karamihan ng nakasulat sa app.';
  static const String setupConsentTitle = 'Pahintulot';
  static const String consentAgree = 'Sumasang-ayon po ako';
  static const String consentBody = '''Ang Alalay ay isang app, hindi tao o doktor.

• Binabasa nito nang malakas ang papel, gamot at text, at tinatandaan ang mga sinasabi ninyo.
• Lahat ng naitala ay nasa teleponong ito lang, naka-encrypt.
• Hindi itinatabi ang inyong boses. Hindi ipinapadala ang mga litrato.
• Kapag may internet, ang ilang tanong ay ipinapadala bilang text sa AI ng Google (Gemini) para maintindihan. Ang pagkilala sa boses ay maaari ring dumaan sa Google.
• Hindi nagbibigay ang Alalay ng payo tungkol sa gamot o sakit.
• Kusang-loob ang paglahok. Maaari ninyong burahin ang lahat anumang oras.''';
  static const String consentFormNote =
      'Gamitin ang opisyal na consent form ng pag-aaral kasabay nito.';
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
  static const String medicineName = 'Pangalan ng gamot';
  static const String medicineNameHint = 'Hal. Losartan (walang dose)';
  static const String addTime = 'Magdagdag ng oras';
  static const String addMedicine = 'Idagdag ang gamot';
  static const String noMedicines = 'Wala pang gamot na nailagay.';
  static const String removeTime = 'Alisin ang oras';
  static const String removeMedicine = 'Alisin ang gamot';
  static const String setupPracticeTitle = 'Sanayin at Pamilya';
  static const String practiceTime = 'Oras ng pagsasanay';
  static const String changeTime = 'Palitan ang oras';
  static const String familyPhone = 'Numero ng kapamilya';
  static const String familyPhoneHint = 'Hal. 0917 123 4567';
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
      'din ang Settings > Battery > Alalay at piliin ang "Allow background '
      'activity" o "No restrictions".';
  static const String setupDoneTitle = 'Handa na';
  static const String simulan = 'Simulan';
  static const String consentMissing = 'Kailangan pa ang pahintulot.';
  static const String summaryMedicines = 'Mga gamot';
  static const String summaryPractice = 'Oras ng pagsasanay';
  static const String summaryFamily = 'Kapamilya';

  // Placeholders while a module is still being built
  static const String comingSoon = 'Ginagawa pa po ang bahaging ito.';

  // Startup error
  static const String startupError =
      'May problema po sa pagbukas ng Alalay. Pakisara at pakibuksan ulit.';
}
