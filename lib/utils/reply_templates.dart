import 'package:intl/intl.dart';

import '../models/memory.dart';

/// Fixed spoken replies with "po". Save, recall and reminder replies always
/// come from here, so Alalay sounds the same online and offline.
///
/// Every reply is at most three short sentences.
abstract final class ReplyTemplates {
  // ---- General ----
  static const String saved = 'Naitala ko na po.';
  static const String cancelled = 'Sige po, hindi ko itatala.';
  static const String notFound = 'Wala pa po akong naitalang tungkol diyan.';
  static const String needInternet = 'Kailangan po ng internet para diyan.';
  static const String pakiulit = 'Pakiulit po?';
  static const String waitAMoment = 'Sandali lang po.';
  static const String deleted = 'Nabura ko na po.';

  // ---- Safety ----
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

  // ---- Setup (SU-01 to SU-08) ----
  static const String setupWelcome =
      'Magandang araw po! Ako po si Alalay. Pumili po muna tayo ng wika.';
  static const String setupConsent =
      'Bago po tayo magsimula, pakibasa po ang pahintulot. '
      'Pindutin po ang Sumasang-ayon kung payag kayo.';
  static const String setupConsentRequired =
      'Kailangan po muna ang inyong pahintulot bago magpatuloy.';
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
  static const String speechNotHeard =
      'Hindi ko po kayo narinig. Pakiulit po.';
  static const String setupMedicines =
      'Ilagay po ang pangalan ng bawat gamot at ang oras ng pag-inom. '
      'Pangalan at oras lang po, walang dose.';
  static const String medicineDoseRejected =
      'Pangalan lang po ng gamot ang ilalagay, walang dose. Pakiulit po.';
  static const String medicineNeedsNameAndTime =
      'Kailangan po ang pangalan ng gamot at kahit isang oras.';
  static String confirmMedicine(String name, List<String> times) =>
      'Itatala ko po: $name, tuwing ${_joinFil(times)}. Tama po ba?';
  static const String setupPracticeFamily =
      'Pumili po ng oras ng pagsasanay araw-araw. Ilagay din po ang numero '
      'ng isang kapamilyang matatawagan.';
  static const String invalidPhone =
      'Mukhang mali po ang numero. Pakisuri po ulit.';
  static const String setupPermissions =
      'Kailangan ko po ng ilang pahintulot para gumana nang maayos. '
      'Pindutin po ang bawat Payagan.';
  static const String permissionCamera =
      'Kailangan ko po ang camera para mabasa ang papel, gamot at text.';
  static const String permissionMicrophone =
      'Kailangan ko po ang mikropono para marinig kayo. '
      'Hindi ko po itinatabi ang inyong boses.';
  static const String permissionNotifications =
      'Kailangan ko po ito para maipaalala ang gamot at mga petsa.';
  static const String permissionExactAlarms =
      'Kailangan ko po ito para tumunog ang paalala sa eksaktong oras. '
      'Bubuksan ko po ang Settings, pakibuksan po ang switch para kay Alalay.';
  static const String permissionFullScreen =
      'Kailangan ko po ito para lumabas ang paalala sa buong screen. '
      'Bubuksan ko po ang Settings, pakibuksan po ang switch para kay Alalay.';
  static const String permissionBattery =
      'Kailangan ko po ito para hindi patayin ng telepono ang mga paalala. '
      'Pindutin po ang Payagan sa susunod na tanong.';
  static const String permissionDenied =
      'Hindi pa po ito pinayagan. Pindutin po ang Buksan ang Settings at '
      'payagan si Alalay.';
  static const String setupDone =
      'Tapos na po ang pagsisimula. Pindutin po ang Simulan para magamit si '
      'Alalay.';

  /// "8:00 ng umaga at 8:00 ng gabi", "a, b at c".
  static String _joinFil(List<String> items) {
    if (items.length <= 1) return items.join();
    return '${items.sublist(0, items.length - 1).join(', ')} at ${items.last}';
  }

  // ---- Confirm before saving ----
  /// "Itatala ko po: salamin, nasa ibabaw ng ref. Tama po ba?"
  static String confirmSave(Memory m) => 'Itatala ko po: ${describe(m)}. '
      'Tama po ba?';

  static String confirmDelete(Memory m) =>
      'Buburahin ko po: ${describe(m)}. Tama po ba?';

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

  // ---- Recall ----
  /// "Kaninang 8:15 ng umaga po, sinabi ninyong ..." plus an age note when
  /// the record is more than 3 days old.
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
    'Enero', 'Pebrero', 'Marso', 'Abril', 'Mayo', 'Hunyo', 'Hulyo',
    'Agosto', 'Setyembre', 'Oktubre', 'Nobyembre', 'Disyembre',
  ];

  static const List<String> daysFil = [
    'Lunes', 'Martes', 'Miyerkules', 'Huwebes', 'Biyernes', 'Sabado',
    'Linggo',
  ];

  /// "Nobyembre 20".
  static String monthDay(DateTime d) => '${monthsFil[d.month - 1]} ${d.day}';

  /// "Lunes, Nobyembre 20".
  static String dayName(DateTime d) =>
      '${daysFil[d.weekday - 1]}, ${monthDay(d)}';

  /// "₱1,250.00" for amounts read from bills.
  static String peso(num amount) =>
      NumberFormat.currency(locale: 'en_PH', symbol: '₱').format(amount);

  static String _withNasa(String place) {
    final lower = place.toLowerCase();
    if (lower.startsWith('nasa ') || lower.startsWith('sa ')) {
      return lower.startsWith('sa ') ? 'na$place' : place;
    }
    return 'nasa $place';
  }
}
