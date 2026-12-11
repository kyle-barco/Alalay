import 'package:intl/intl.dart';

import '../models/detected_date.dart';
import '../models/app_settings.dart';
import '../models/memory.dart';
import '../models/reminder.dart';

/// Fixed spoken replies with "po". Save, recall, reminder, refusal and
/// urgent replies always come from here, so Lai sounds the same online and
/// offline.
///
/// Every complete reply is at most three short sentences. Run
/// `python .claude/skills/alalay-safety-and-voice/scripts/check_replies.py`
/// after changing this file.
abstract final class ReplyTemplates {
  // ---- General ----
  static const String saved = 'Naitala ko na po.';
  static const String cancelled = 'Sige po, hindi ko itatala.';
  static const String notFound = 'Wala pa po akong naitalang tungkol diyan.';
  static const String needInternet = 'Kailangan po ng internet para diyan.';
  static const String pakiulit = 'Pakiulit po?';
  static const String waitAMoment = 'Sandali lang po.';
  static const String deleted = 'Nabura ko na po.';
  static const String undone = 'Sige po, binura ko na ang huling naitala.';
  static const String edited = 'Napalitan ko na po.';
  static const String unchanged = 'Sige po, walang binago.';
  static const String stopped = 'Sige po, tumigil na ako.';

  // ---- Safety ----
  static const String noFamilyPhoneYet =
      'Wala pa po akong numero ng kapamilya. Idagdag po ito sa Settings.';

  static const String medicalRefusal =
      'Pasensya na po, hindi po ako makapagbibigay ng payo tungkol sa gamot. '
      'Mas mabuti pong tanungin ang inyong doktor o parmasyutiko.';
  static const String urgent =
      'Mukhang kailangan po ninyo ng tulong. '
      'Pindutin po ang Tawagan ang pamilya o 911.';

  /// Medicine labels are read word for word.
  static String readLabel(String text) =>
      'Ayon po sa nakasulat: $text. '
      'Para sa tamang pag-inom, tanungin po ang inyong doktor o parmasyutiko.';
  static const String labelIntro = 'Ayon po sa nakasulat:';
  static const String labelReferral =
      'Para sa tamang pag-inom, tanungin po ang inyong doktor o parmasyutiko.';

  // ---- Setup ----
  static const String setupWelcome =
      'Magandang araw po! Ako po si Lai, ang katulong ninyo sa AlalAi. '
      'Pumili po muna tayo ng wika.';
  static const String setupConsent =
      'Bago po tayo magsimula, pakinggan o basahin po ang kasunduan. '
      'Pindutin po ang Sumasang-ayon kung payag kayo.';
  static const String setupConsentRequired =
      'Kailangan po muna ang inyong pahintulot bago magpatuloy.';
  static const String setupPhone =
      'Kayo lang po ba ang gumagamit ng teleponong ito, o may kasama kayo?';
  static const String setupLock =
      'Lalagyan ko po ng kandado ang Library at Pamilya. Pumili po ng apat '
      'na numero bilang PIN, at ilagay ito nang dalawang beses.';
  static const String pinSaved = 'Naitala ko na po ang PIN.';
  static const String pinMismatch =
      'Hindi po magkapareho ang dalawang PIN. Pakiulit po.';
  static const String pinInvalid = 'Apat na numero po ang PIN. Pakiulit po.';
  static const String fingerprintMissing =
      'Walang fingerprint na naka-set sa teleponong ito. PIN na lang po ang '
      'gagamitin natin.';
  static const String setupReading =
      'Tingnan po ang mga linya. Pindutin po ang pinakamaliit na linyang '
      'nababasa ninyo nang malinaw.';
  static const String setupReadingChosen =
      'Salamat po. Ganito na po kalaki ang mga titik.';

  static const String setupListening =
      'Pakinggan po ako. Ayusin po ang lakas, bilis at tono hanggang '
      'malinaw sa inyo.';
  static const String listeningSample =
      'Magandang araw po. Ganito po ang boses ko. Malinaw po ba?';
  static const String setupVoiceCheck =
      'Susuriin ko po kung may Filipinong boses at pananalita ang telepono. '
      'Pindutin po ang Subukan at sabihin ang Magandang umaga.';
  static const String speechTestPrompt = 'Sabihin po ngayon: Magandang umaga.';
  static String speechTestHeard(String text) => 'Narinig ko po: $text.';
  static const String speechPackMissing =
      'Wala pong offline na Filipino na pananalita sa teleponong ito. '
      'Kapag walang internet, gamitin po ang malalaking pindutan.';
  static const String speechNotHeard = 'Hindi ko po kayo narinig. Pakiulit po.';

  /// A setting could not be saved; nothing changed.
  static const String settingNotSaved =
      'Hindi ko po ito na-save. Pakisubukan po ulit.';
  static const String setupMedicines =
      'May iniinom po ba kayong gamot araw-araw? Ilagay po ang pangalan o '
      'para saan, ang oras, at ilang araw. Kung wala, pindutin po ang Wala '
      'akong gamot.';
  static const String medicineDoseRejected =
      'Pangalan lang po ng gamot ang ilalagay, walang dose. Pakiulit po.';
  static const String medicineNeedsTime =
      'Kailangan po ng kahit isang oras ng pag-inom.';
  static const String medicineBadDays =
      'Ilang araw po? Maglagay po ng numero, o piliin ang Walang katapusan.';

  /// "Itatala ko po: Gamot sa umaga, tuwing 8:00 ng umaga, sa loob ng 7
  /// araw. Tama po ba?"
  static String confirmMedicine(String name, List<String> times, int? days) =>
      'Itatala ko po: $name, tuwing ${_joinFil(times)}, '
      '${days == null ? 'araw-araw na walang katapusan' : 'sa loob ng $days araw'}. '
      'Tama po ba?';
  static const String noMedicines =
      'Sige po, walang gamot na itatala. Maaari po itong idagdag mamaya.';
  static const String setupPractice =
      'Pumili po ng oras ng pagsasanay araw-araw. Dalawa o tatlong maikling '
      'tanong lang po ito.';
  static const String setupFamily =
      'Kung gusto po ninyo, ilagay ang numero ng isang kapamilya. '
      'Ito po ang tatawagan ng pindutang Tawagan ang pamilya.';
  static const String invalidPhone =
      'Mukhang mali po ang numero. Pakisuri po ulit.';
  static const String setupPermissions =
      'Kailangan ko po ng ilang pahintulot para gumana nang maayos. '
      'Pindutin po ang bawat kahon.';
  static const String setupPermissionsRequired =
      'Pakicheck po muna ang mga kailangan bago tayo tumuloy.';
  static const String permissionCamera =
      'Kailangan ko po ang camera para mabasa ang papel, gamot at text.';
  static const String permissionMicrophone =
      'Kailangan ko po ang mikropono para marinig kayo. '
      'Hindi ko po itinatabi ang inyong boses.';
  static const String permissionNotifications =
      'Kailangan ko po ito para maipaalala ang gamot at mga petsa.';
  static const String permissionExactAlarms =
      'Kailangan ko po ito para tumunog ang paalala sa eksaktong oras. '
      'Bubuksan ko po ang Settings, pakibuksan po ang switch para sa AlalAi.';
  static const String permissionFullScreen =
      'Kailangan ko po ito para lumabas ang paalala sa buong screen. '
      'Bubuksan ko po ang Settings, pakibuksan po ang switch para sa AlalAi.';
  static const String permissionBattery =
      'Kailangan ko po ito para hindi patayin ng telepono ang mga paalala. '
      'Pindutin po ang Payagan sa susunod na tanong.';
  static const String permissionDenied =
      'Hindi pa po ito pinayagan. Pindutin po ang Buksan ang Settings at '
      'payagan ang AlalAi.';
  static const String permissionBlocked =
      'Hindi na po lumalabas ang tanong para dito. Bubuksan ko po ang '
      'Settings; pindutin po ang Permissions at payagan ang AlalAi.';
  static const String setupDone =
      'Tapos na po ang pagsisimula. Pindutin po ang Pumunta sa Home para '
      'magamit ang AlalAi.';
  static const String setupDownloads =
      'Susuriin ko po kung may Filipinong boses at pananalita ang telepono. '
      'Maaari rin pong i-download si Lai para gumana kahit walang internet.';

  /// A Home setup card was finished with Tapos (or its "none" answer).
  static const String setupTaskDone = 'Salamat po. Naitala ko na po ito.';

  /// "8:00 ng umaga at 8:00 ng gabi", "a, b at c".
  static String _joinFil(List<String> items) {
    if (items.length <= 1) return items.join();
    return '${items.sublist(0, items.length - 1).join(', ')} at ${items.last}';
  }

  // ---- Save with "Mali", and confirm-first changes ----
  /// Level 2a: "Naitala ko po: salamin, nasa ibabaw ng ref."
  static String savedMemory(Memory m) => 'Naitala ko po: ${describe(m)}.';

  /// When auto-save is off: "Itatala ko po: ... Tama po ba?"
  static String confirmSave(Memory m) =>
      'Itatala ko po: ${describe(m)}. '
      'Tama po ba?';

  static String confirmDelete(Memory m) =>
      'Buburahin ko po: ${describe(m)}. Tama po ba?';

  static String confirmEdit(Memory m) =>
      'Papalitan ko po ito ng: ${describe(m)}. Tama po ba?';

  /// Short description of a memory for repeat-back and recall.
  static String describe(Memory m) {
    final item = m.item?.trim();
    final place = m.place?.trim();
    final content = m.content?.trim();
    switch (m.category) {
      case MemoryCategory.itemLocation:
        return '$item, ${_withNasa(place ?? '')}';
      case MemoryCategory.homeCheck:
        return '$item, $content';
      case MemoryCategory.medicineLog:
        return 'nakainom na po kayo ng $item';
      case MemoryCategory.conversationNote:
      case MemoryCategory.personalInfo:
      case MemoryCategory.document:
        if (item != null && content != null) return '$item: $content';
        return item ?? content ?? '';
    }
  }

  /// "Ipapaalala ko po sa Lunes, Nobyembre 30, 3:00 ng hapon: magpa-check-up. Tama po ba?"
  static String confirmReminder(String title, DateTime at) =>
      'Ipapaalala ko po sa ${dayName(at)}, ${clockPhrase(at)}: $title. '
      'Tama po ba?';

  static const String openingScreen = 'Sige po, binubuksan ko.';
  static const String laiError =
      'Pasensya na po, may problema. Pakisubukan po ulit.';

  // ---- Lai online / offline ----
  static const String offlineNeedInternet =
      'Wala pong internet ngayon, kaya hindi ko pa po ito masagot. '
      'Pindutin po ang Subukan ulit kapag may internet na.';
  static const String aiFailed =
      'Hindi ko po makuha ang sagot ngayon. Pindutin po ang Subukan ulit.';
  static const String aiSlow =
      'Matagal po ang sagot ngayon, mahina po yata ang internet. '
      'Pindutin po ang Subukan ulit.';
  static const String aiNotConfigured =
      'Hindi pa po naka-set ang online na sagot sa app na ito. '
      'Pakisabi po sa gumawa ng app.';
  static const String aiKeyProblem =
      'May problema po sa koneksyon ng online na sagot. '
      'Pakisabi po sa gumawa ng app.';
  static const String aiBusy =
      'Marami po ang nagtatanong ngayon. Pindutin po ang Subukan ulit mamaya.';
  // ---- Lai history (lai-sessions) ----
  static const String confirmDeleteSession =
      'Buburahin ko po ang usapang ito. Tama po ba?';
  static const String sessionDeleted = 'Nabura ko na po ang usapan.';
  static const String sessionKept = 'Sige po, hindi ko buburahin.';
  static const String sessionPinned = 'Naka-pin na po ang usapan.';
  static const String sessionUnpinned = 'Inalis ko na po ito sa pin.';
  static const String sessionArchived = 'Naka-archive na po ang usapan.';
  static const String sessionUnarchived = 'Ibinalik ko na po ang usapan.';
  static const String sessionRenamed = 'Napalitan ko na po ang pangalan.';
  static const String sessionChangeFailed =
      'Hindi ko po ito nabago. Subukan po ulit.';
  static const String historyUnavailable =
      'Hindi ko po mabuksan ang mga lumang usapan ngayon.';
  static const String sessionDeleteFailed =
      'Hindi ko po nabura ang usapan. Pakisubukan po ulit.';

  // ---- Lai answers from the phone (online or offline) ----
  static String localTime(DateTime now) => 'Ngayon po ay ${clockPhrase(now)}.';
  static String localDate(DateTime now) =>
      'Ngayon po ay ${dayName(now)}, ${now.year}.';
  static const String localHelp =
      'Kaya ko pong tandaan kung saan ninyo inilagay ang mga gamit, at '
      'ipaalala ang gamot at lakad. Itanong lang po, gaya ng '
      '"Nasaan ang salamin ko?"';
  static const String localGreeting =
      'Mabuti po, salamat. Ano po ang maitutulong ko?';
  static const String localThanks = 'Walang anuman po.';
  static const String noRemindersToday =
      'Wala na po kayong paalala ngayong araw.';
  static const String noNextReminder = 'Wala pa po kayong susunod na paalala.';

  /// "May 2 paalala pa po kayo ngayong araw: inom ng gamot, 3:00 ng hapon;
  /// lakad, 5:00 ng hapon." Lists at most three, in one sentence.
  static String remindersToday(List<Reminder> list) {
    if (list.isEmpty) return noRemindersToday;
    final items = list
        .take(3)
        .map((r) => '${r.title}, ${clockPhrase(r.dueAt)}')
        .join('; ');
    return 'May ${list.length} paalala pa po kayo ngayong araw: $items.';
  }

  static String nextReminder(Reminder? r) => r == null
      ? noNextReminder
      : 'Ang susunod po ay sa ${dayName(r.dueAt)}, ${clockPhrase(r.dueAt)}: '
            '${r.title}.';

  // ---- Recall ----
  /// "Kaninang 8:15 ng umaga po, itinala ninyo. Ang salamin po ay nasa ..."
  /// plus an age note when the record is more than 3 days old.
  static String recall(Memory m, DateTime now) {
    final when = timePhrase(m.createdAt, now);
    final answer = switch (m.category) {
      MemoryCategory.itemLocation =>
        'Ang ${m.item} po ay ${_withNasa(m.place ?? '')}.',
      MemoryCategory.homeCheck => 'Ang ${m.item} po ay ${m.content}.',
      MemoryCategory.medicineLog => 'Nakainom na po kayo ng ${m.item}.',
      _ => '${describe(m)}.',
    };
    if (now.difference(m.createdAt) > const Duration(days: 3)) {
      return '$answer Medyo matagal na po ito, noong ${dayName(m.createdAt)}.';
    }
    return '$when, itinala ninyo. $answer';
  }

  // ---- Basahin ----
  static const String basahinIntro =
      'Itapat po ang camera sa papel, gamot o text. Pindutin po ang Basahin '
      'kapag handa na.';
  static const String hintTooDark =
      'Medyo madilim po. Bubuksan ko po ang ilaw.';
  static const String hintTooFar = 'Ilapit pa po nang kaunti.';
  static const String hintNoText =
      'Wala pa po akong makitang sulat. Itapat po sa papel.';
  static const String hintReady = 'Handa na po. Pindutin po ang Basahin.';
  static const String cameraUnavailable =
      'Hindi ko po mabuksan ang camera. Pumili na lang po ng litrato sa '
      'Gallery.';
  static const String reading = 'Binabasa ko na po.';
  static const String noTextFound =
      'Wala po akong nabasang sulat. Subukan po ulit, mas malapit at mas '
      'maliwanag.';
  static const String ocrFailed =
      'May problema po sa pagbasa. Subukan po ulit.';
  static const String doneReading =
      'Tapos na po. Pindutin po ang Ulitin, Magtanong o I-save ito.';
  static const String askPrompt =
      'Ano po ang gusto ninyong itanong tungkol sa papel?';
  static const String askNotFoundOffline =
      'Hindi ko po makita iyan sa papel. Babasahin ko po ang buong nakasulat.';
  static String documentAnswer(String quotedLine) =>
      'Ayon po sa nakasulat: $quotedLine.';

  /// "May petsa po rito: Due date, Lunes, Nobyembre 30. Gusto po ba
  /// ninyong paalalahanan ko kayo?"
  static String dateOffer(DetectedDate d) =>
      'May petsa po rito: ${dateLabel(d.label)}, ${dayName(d.date)}. '
      'Gusto po ba ninyong paalalahanan ko kayo?';

  /// "Sige po, ipapaalala ko sa Lunes, Nobyembre 30, 8:00 ng umaga."
  static String reminderSet(DateTime at) =>
      'Sige po, ipapaalala ko sa ${dayName(at)}, ${clockPhrase(at)}.';

  /// Evening before and morning of: "Sige po, ipapaalala ko sa Linggo,
  /// Nobyembre 29, 7:00 ng gabi, at sa Lunes, Nobyembre 30, 8:00 ng umaga."
  static String reminderPairSet(DateTime first, DateTime second) =>
      'Sige po, ipapaalala ko sa ${dayName(first)}, ${clockPhrase(first)}, '
      'at sa ${dayName(second)}, ${clockPhrase(second)}.';
  static const String reminderPast =
      'Lumipas na po ang petsang iyan, kaya hindi ko na ito ipapaalala.';

  static const String askReminderWhat = 'Ano po ang gusto ninyong ipaalala?';

  static String askReminderWhatFor(DateTime at) =>
      'Ano po ang gusto ninyong ipaalala sa ${dayName(at)}, ${clockPhrase(at)}?';

  static const String askReminderWhen =
      'Anong petsa at oras po ninyo gustong ma-remind?';

  static String askReminderWhenFor(String title) =>
      'Anong petsa at oras po ninyo gustong ipaalala: $title?';

  static String dateLabel(DateLabel label) => switch (label) {
    DateLabel.dueDate => 'huling araw ng bayad',
    DateLabel.checkup => 'check-up',
    DateLabel.expiry => 'expiry',
    DateLabel.generic => 'petsa',
  };

  // ---- Paalala (reminder alerts) ----
  // The notification title and body are shown on the lock screen; the same
  // question is spoken and captioned on the Paalala screen. Never a dose.
  static String alertTitle(ReminderType type) =>
      type == ReminderType.medicine ? 'Oras na po ng gamot' : 'Paalala po';

  /// Contextual notification prompt based on reminder type and clean title.
  static String alertQuestion(ReminderType type, String title) {
    final clean = title.trim();
    final lower = clean.toLowerCase();
    if (type == ReminderType.medicine) {
      final isGeneric =
          lower == 'gamot' ||
          lower == 'medicine' ||
          lower == 'iinom ng gamot' ||
          lower == 'uminom ng gamot';
      return isGeneric
          ? 'Oras na po para uminom ng gamot. Nainom na po ba ninyo?'
          : 'Oras na po para uminom ng $clean. Nainom na po ba ninyo ito?';
    }
    if (type == ReminderType.appointment) {
      return lower == 'appointment'
          ? 'Oras na po para sa inyong appointment. Nakapunta na po ba kayo?'
          : 'Oras na po para sa inyong $clean. Nakapunta na po ba kayo?';
    }
    if (RegExp(r'\b(?:tawagan|tawag|call)\b').hasMatch(lower)) {
      return 'Oras na po para $clean. Natawagan na po ba ninyo siya?';
    }
    if (RegExp(r'\b(?:pumunta|puntahan|palengke|simbahan|ospital|go to)\b')
        .hasMatch(lower)) {
      return 'Oras na po para $clean. Natuloy po ba kayo?';
    }
    return 'Paalala po: Oras na para $clean. Nagawa na po ba ninyo?';
  }

  static String reminderConfirmed(ReminderType type) =>
      type == ReminderType.medicine
      ? 'Sige po, naitala ko na pong nakainom na kayo.'
      : 'Sige po, naitala ko na pong tapos na ito.';
  static const String reminderSnoozed =
      'Sige po, paaalalahanan ko po kayo ulit sa loob ng 10 minuto.';
  static const String reminderGivenUp =
      'Sige po, hindi ko na po ito uulitin. Maaari po itong makita sa Home.';
  static const String reminderAlreadyAnswered =
      'Nasagot na po ang paalalang ito.';
  static const String reminderNotUnderstood =
      'Hindi ko po naintindihan. Pindutin po ang Oo, Hindi pa o Mamaya na.';
  static const String exactAlarmDenied =
      'Hindi po eksakto ang oras ng mga paalala dahil hindi pa pinayagan '
      'ang eksaktong alarma. Buksan po ang Settings at payagan ang AlalAi.';

  // ---- Library ----
  static const String libraryEmpty =
      'Wala pa pong naitala. Sabihin lang po kay Lai ang gusto ninyong '
      'tandaan.';
  static const String locked =
      'Naka-lock po ito. Gamitin po ang fingerprint o PIN.';
  static const String unlockFailed =
      'Hindi po tama. Subukan po ulit, o gamitin ang PIN.';

  // ---- Profile ----
  static const String eraseConfirm1 =
      'Buburahin ko po ang lahat ng naitala sa AlalAi. Sigurado po ba kayo?';
  static const String eraseConfirm2 =
      'Hindi na po ito maibabalik. Burahin na po ba talaga?';
  static const String erased =
      'Nabura ko na po ang lahat. Magsisimula po tayo ulit.';

  // ---- Time and money phrases (fragments, no final punctuation) ----

  /// "Kaninang 8:15 ng umaga po", "Kahapon ng 3:00 ng hapon po",
  /// "Noong Nobyembre 20 po".
  static String timePhrase(DateTime at, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(at.year, at.month, at.day);
    final daysAgo = today.difference(day).inDays;
    final time = clockPhrase(at);
    if (daysAgo == 0) return 'Kaninang $time po';
    if (daysAgo == 1) return 'Kahapon ng $time po';
    return 'Noong ${monthDay(at)} po';
  }

  /// "8:15 ng umaga", "3:00 ng hapon", "7:30 ng gabi".
  static String clockPhrase(DateTime t) {
    final hour12 = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    final part = switch (t.hour) {
      < 12 => 'ng umaga',
      12 => 'ng tanghali',
      < 18 => 'ng hapon',
      _ => 'ng gabi',
    };
    return '$hour12:$minute $part';
  }

  static const List<String> monthsFil = [
    'Enero',
    'Pebrero',
    'Marso',
    'Abril',
    'Mayo',
    'Hunyo',
    'Hulyo',
    'Agosto',
    'Setyembre',
    'Oktubre',
    'Nobyembre',
    'Disyembre',
  ];

  static const List<String> daysFil = [
    'Lunes',
    'Martes',
    'Miyerkules',
    'Huwebes',
    'Biyernes',
    'Sabado',
    'Linggo',
  ];

  /// "Nobyembre 20".
  static String monthDay(DateTime d) => '${monthsFil[d.month - 1]} ${d.day}';

  /// "Lunes, Nobyembre 20".
  static String dayName(DateTime d) =>
      '${daysFil[d.weekday - 1]}, ${monthDay(d)}';

  /// "Nobyembre 20, 2026".
  static String fullDate(DateTime d) => '${monthDay(d)}, ${d.year}';

  /// "₱1,250.00" for amounts read from bills.
  static String peso(num amount) =>
      NumberFormat.currency(locale: 'en_PH', symbol: '₱').format(amount);

  // ---- Sanayin (recall practice, SA-01 to SA-08) ----

  static const String practiceInvite = 'Magsanay po tayo sandali?';
  static const String practiceAlertTitle = 'Sanayin';
  static const String practiceLater = 'Sige po, magsasanay po tayo mamaya.';
  static const String practiceNothingDue =
      'Wala pa po tayong pagsasanayan ngayon. Salamat po.';
  static const String practiceCorrect = 'Tama po! Magaling.';
  static const String practiceDone = 'Tapos na po tayo. Salamat po!';
  static const String practiceError =
      'Pasensya na po, may problema. Subukan po natin ulit mamaya.';

  /// Kind feedback for a miss; shows what the senior saved (SA-07).
  /// Only the first sentence of [saved] is read, so a long note keeps the
  /// reply within three sentences (CC-02).
  static String practiceWrong(String saved) {
    final first = saved.trim().split(RegExp(r'(?<=[.!?])\s+')).first;
    return 'Ayos lang po. Ang itinala ninyo: $first';
  }

  static String practiceAskLocation(String item) => 'Nasaan po ang $item?';
  static String practiceAskInfo(String item) => 'Ano po ang $item?';
  static String practiceAskDate(String item) => 'Kailan po ang $item?';
  static String practiceAskNote(String? item) => item == null || item.isEmpty
      ? 'Ano po ang naitala ninyong usapan?'
      : 'Ano po ang naitala ninyo tungkol sa $item?';

  static String practiceHintCategory(String category) =>
      'Subukan po natin ulit. Ito po ay tungkol sa $category.';

  // ---- Lai: a photo from the + button (lai-photo) ----

  /// "Nabasa ko po ang larawan: MERALCO. Total Amount Due P 1,250.00.
  /// Itanong po ninyo ..."
  static String photoSummary(String title, String content) {
    String clean(String t) => t.trim().replaceAll(RegExp(r'[.;:,\s]+$'), '');
    final head = clean(title);
    final body = clean(content);
    final read = body.isEmpty || body == head ? head : '$head. $body';
    return 'Nabasa ko po ang larawan: $read. '
        'Itanong po ninyo kung may gusto kayong malaman tungkol dito.';
  }

  static const String photoMedicineLabel =
      'Mukhang label po ito ng gamot. Pindutin po ang Buksan sa Basahin para '
      'mabasa ang buong nakasulat. Para sa tamang pag-inom, tanungin po ang '
      'inyong doktor o parmasyutiko.';
  static const String photoNotFound =
      'Hindi ko po makita iyan sa larawan. Pindutin po ang Buksan sa Basahin '
      'para mabasa ang buong nakasulat.';

  static const String scamWarning =
      'Mag-ingat po. May nakita pong posibleng scam sa mensaheng ito. '
      'Huwag po ibigay ang inyong PIN o OTP.';

  // ---- Offline app commands (lai-offline-commands) ----
  static const String cmdNavHome = 'Sige po, pupunta na tayo sa Home.';
  static const String cmdNavPaalala = 'Sige po, pupunta na tayo sa Paalala.';
  static const String cmdNavSanayin = 'Sige po, pupunta na tayo sa Sanayin.';
  static const String cmdNavMagsalita = 'Sige po, handa na po akong makinig.';
  static const String cmdNavLai = 'Sige po, nandito na po tayo kay Lai.';
  static const String cmdNavSettings =
      'Sige po, binubuksan ko na ang Settings.';
  static const String cmdNavBack = 'Sige po, babalik na tayo.';

  static const String cmdLightMode =
      'Sige po, ginawa ko nang mas maliwanag ang screen.';
  static const String cmdDarkMode = 'Sige po, inilipat ko na po sa dark mode.';

  static const String cmdTextBigger =
      'Sige po, pinalaki ko na po nang kaunti ang mga letra.';
  static const String cmdTextSmaller =
      'Sige po, pinaliit ko na po nang kaunti ang mga letra.';
  static const String cmdTextReset =
      'Sige po, ibinalik ko na po sa normal ang laki ng mga letra.';
  static const String cmdTextAtMax =
      'Nasa pinakamalaki na po ang laki ng mga letra.';
  static const String cmdTextAtMin =
      'Nasa pinakamaliit na po ang laki ng mga letra.';

  static const String cmdVolumeUp = 'Sige po, lalakasan ko na po ang boses ko.';
  static const String cmdVolumeDown =
      'Sige po, hihinaan ko na po ang boses ko.';
  static const String cmdVolumeReset =
      'Sige po, ibinalik ko na po sa normal ang lakas ng boses ko.';
  static const String cmdVolumeAtMax = 'Nasa pinakamalakas na po ang boses ko.';
  static const String cmdVolumeAtMin = 'Nasa pinakamahina na po ang boses ko.';

  static const String cmdSpeedUp =
      'Sige po, bibilisan ko na po nang kaunti ang pagsasalita ko.';
  static const String cmdSpeedDown =
      'Sige po, babagalan ko na po nang kaunti ang pagsasalita ko.';
  static const String cmdSpeedReset =
      'Sige po, ibinalik ko na po sa normal ang bilis ng pagsasalita ko.';
  static const String cmdSpeedAtMax =
      'Nasa pinakamabilis na po ang pagsasalita ko.';
  static const String cmdSpeedAtMin =
      'Nasa pinakamabagal na po ang pagsasalita ko.';

  static const String cmdClarifyVisibility =
      'Gusto po ba ninyong palakihin ang mga letra, o gawing mas maliwanag ang screen?';
  static const String cmdClarifyFollowUp =
      'Alin po ang gusto ninyong ayusin: ang laki ng letra, lakas ng boses, o bilis ng pagsasalita?';
  static const String cmdClarifyAmbiguous =
      'Hindi po ako sigurado kung alin ang gusto ninyong gawin. Pakiulit po?';

  static String _withNasa(String place) {
    final lower = place.toLowerCase();
    if (lower.startsWith('nasa ') || lower.startsWith('sa ')) {
      return lower.startsWith('sa ') ? 'na$place' : place;
    }
    return 'nasa $place';
  }

  static String stillThere(AppLanguage language) =>
      language == AppLanguage.english
      ? 'Are you still there?'
      : 'Andyan pa po ba kayo?';
}
