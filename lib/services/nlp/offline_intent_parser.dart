import '../../models/memory.dart';
import '../../models/parsed_intent.dart';
import '../../models/reminder.dart';
import 'date_parser.dart';

/// Rule-based intent parser for Lai's core phrases. It runs offline, on
/// timeout, at the free-tier limit, and when "Gamitin ang online AI" is off,
/// and produces the same [ParsedIntent] type as Gemini.
///
/// SafetyRules always runs before this parser; it does not look for urgent
/// or medical words itself.
///
/// Phrases covered (Filipino, English and Taglish):
/// * "Tandaan mo, nasa ibabaw ng ref yung salamin ko" (item location)
/// * "Naka-lock na ang pinto", "Napatay ko na ang kalan" (home check)
/// * "Nakainom na ako ng Losartan" (medicine log)
/// * "Tandaan mo, sabi ng doktor bumalik sa Disyembre" (conversation note)
/// * "Tandaan mo, ang kaarawan ng apo ko ay Marso 3" (personal info)
/// * "Nasaan ang salamin ko?", "Nakainom na ba ako?", "Naka-lock ba ang
///   pinto?", "Ano ang sabi ng doktor?" (recall)
/// * "Paalalahanan mo ako bukas ng alas tres" (reminder)
/// * "Mali, nasa mesa pala" (edit), "Burahin mo yung tungkol sa susi"
/// * "Lai, buksan ang Paalala" (open a screen)
class OfflineIntentParser {
  const OfflineIntentParser([this._dates = const DateParser()]);

  final DateParser _dates;

  static const String _article = r'(?:ang\s+mga|ang|yung|ung|iyong|mga|the|my)';
  static const String _lockWords =
      r'naka-?lock|nai-?lock|ni-?lock|nilock|nakasara|naisara|isinara|sinara|'
      r'sarado|napatay|pinatay|nakapatay|patay|naka-?off|in-?off|inoff|'
      r'locked|turned\s+off';

  static final Map<RegExp, AppScreen> _screenWords = {
    RegExp(r'\b(paalala|reminders?)\b'): AppScreen.paalala,
    RegExp(r'\b(sanayin|practice)\b'): AppScreen.sanayin,
    RegExp(r'\b(basahin|camera|scanner|scan)\b'): AppScreen.basahin,
    RegExp(r'\b(library|aklatan|alaala|memories)\b'): AppScreen.library,
    RegExp(r'\b(pamilya|family)\b'): AppScreen.pamilya,
    RegExp(r'\b(profile|settings?|setting)\b'): AppScreen.profile,
    RegExp(r'\b(features|mga\s+gamit)\b'): AppScreen.features,
    RegExp(r'\b(home|simula)\b'): AppScreen.home,
  };

  ParsedIntent parse(String text, {required DateTime now}) {
    final s = _clean(text);
    ParsedIntent make(
      IntentType intent, {
      MemoryCategory? category,
      String? item,
      String? place,
      DateTime? dateTime,
      String? medicineName,
      String? content,
      AppScreen? screen,
    }) => ParsedIntent(
      intent: intent,
      originalText: text,
      path: IntentPath.rules,
      category: category ?? intent.saveCategory,
      item: _blankToNull(item),
      place: _blankToNull(place),
      dateTime: dateTime,
      medicineName: _blankToNull(medicineName),
      content: _blankToNull(content),
      screen: screen,
    );

    if (s.isEmpty) return make(IntentType.unknown);

    // ---- Open a screen ----
    final open = RegExp(
      r'^(?:buksan|open|pumunta\s+sa|punta\s+sa|puntahan|ipakita|'
      r'go\s+to|show)\s+(?:mo\s+)?(?:po\s+)?(?:ang\s+|yung\s+|sa\s+|the\s+)?(.+)$',
    ).firstMatch(s);
    if (open != null) {
      final target = open.group(1)!;
      for (final entry in _screenWords.entries) {
        if (entry.key.hasMatch(target)) {
          return make(IntentType.openScreen, screen: entry.value);
        }
      }
    }

    // ---- "Mali" (undo, or a corrected place) ----
    final mali = RegExp(r'^(?:mali|wrong|hindi\s+tama)\b\s*(?:po\b)?\s*(.*)$')
        .firstMatch(s);
    if (mali != null) {
      final rest = mali.group(1)!.trim();
      final place = RegExp(
        r'^(?:nasa|sa|nandoon\s+sa|in|on)\s+(.+?)(?:\s+pala)?(?:\s+po)?$',
      ).firstMatch(rest);
      return make(
        IntentType.edit,
        place: place == null ? null : _tidy(place.group(1)!),
        content: place == null && rest.isNotEmpty ? _tidy(rest) : null,
      );
    }

    // ---- Delete ----
    final delete = RegExp(
      r'^(?:burahin|bura|alisin|tanggalin|delete|remove|erase)\s+'
      r'(?:mo\s+)?(?:na\s+)?(?:po\s+)?(?:ang\s+|yung\s+|iyong\s+|the\s+)?'
      r'(?:tungkol\s+sa\s+|about\s+)?(.+)$',
    ).firstMatch(s);
    if (delete != null) {
      return make(IntentType.delete, item: _tidy(delete.group(1)!));
    }

    // ---- Set a reminder ----
    final remind = RegExp(
      r'(?:^(?:mag-?)?paalala\b|\b(?:paalalahanan|ipaalala|ipapaalala|pakipaalala|remind)\b)'
      r'(?:\s+(?:mo|nyo|ninyo|me))?(?:\s+(?:po))?(?:\s+(?:ako|sa\s+akin))?'
      r'(?:\s+(?:na|to|para|that))?\s*(.*)$',
    ).firstMatch(s);
    if (remind != null) {
      final rest = remind.group(1)!;
      final when = _dates.parseWhen(rest, now: now) ??
          _dates.parseWhen(s, now: now);
      final title = _reminderTitle(rest);
      return make(
        IntentType.setReminder,
        dateTime: when?.hasTime == true || when?.hasDate == true
            ? when!.dateTime
            : null,
        content: title,
      );
    }

    // Natural personal-intention reminders (Filipino / English / Taglish)
    // when paired with a date or time.
    final stripped = s.replaceFirst(
      RegExp(
        r'^(?:pakitandaan|tandaan|alalahanin|remember)'
        r'(?:\s+(?:mo|nyo|ninyo))?(?:\s+po)?\s*[,:]?\s*(?:na\s+|that\s+)?',
      ),
      '',
    );
    final naturalRemind = RegExp(
      r'^(?:iinom\s+(?:po\s+)?ako\s+(?:ng\s+)?|kailangan\s+ko(?:ng)?\s+|'
      r'pupunta\s+(?:po\s+)?ako\s+|tawagan\s+(?:po\s+)?ko\s+|'
      r'tatawagan\s+(?:po\s+)?ko\s+|magbabayad\s+(?:po\s+)?ako\s+|'
      r'magpacheckup\s+(?:po\s+)?ako\s+|'
      r'i\s+need\s+to\s+|i\s+have\s+to\s+)(.+)$',
    ).firstMatch(stripped);
    if (naturalRemind != null) {
      final when = _dates.parseWhen(stripped, now: now);
      if (when?.hasTime == true || when?.hasDate == true) {
        final title = _reminderTitle(stripped);
        if (title.isNotEmpty) {
          return make(
            IntentType.setReminder,
            dateTime: when!.dateTime,
            content: title,
          );
        }
      }
    }

    // ---- Medicine: question before statement ----
    final medicineAsk = RegExp(
      r'\b(?:nakainom|uminom|nainom|naka-?inom)\s+(?:na\s+)?(?:po\s+)?ba\s+'
      r'(?:ako|ko)\b(?:\s+(?:ng|ang|yung|sa)\s+(.+?))?'
      r'(?:\s+(?:ngayong|kanina|ngayon)\b.*)?$|'
      r'\bdid\s+i\s+(?:take|drink)\s+(?:my\s+)?(.+?)(?:\s+(?:today|this)\b.*)?$',
    ).firstMatch(s);
    if (medicineAsk != null) {
      final name = medicineAsk.group(1) ?? medicineAsk.group(2);
      final medicine = name == null ? null : _tidy(name);
      return make(
        IntentType.recall,
        category: MemoryCategory.medicineLog,
        medicineName: _isGenericMedicine(medicine) ? null : medicine,
      );
    }
    final medicineLog = RegExp(
      r'\b(?:nakainom|uminom|nainom|naka-?inom)\s+na\s+(?:po\s+)?(?:ako|ko)\b'
      r'(?:\s+(?:ng|ang|yung|sa)\s+(.+?))?(?:\s+(?:ngayong|kanina|ngayon)\b.*)?$|'
      r'\bi\s+(?:already\s+)?(?:took|have\s+taken|drank)\s+(?:my\s+)?(.+?)$',
    ).firstMatch(s);
    if (medicineLog != null) {
      final name = medicineLog.group(1) ?? medicineLog.group(2);
      final medicine = name == null ? null : _tidy(name);
      return make(
        IntentType.logMedicine,
        item: _isGenericMedicine(medicine) ? 'gamot' : medicine,
        medicineName: _isGenericMedicine(medicine) ? null : medicine,
        content: 'nakainom na',
      );
    }

    // ---- Home check question ----
    final homeAsk = RegExp(
      '\\b($_lockWords)\\s+(?:ko\\s+)?(?:na\\s+)?(?:po\\s+)?ba\\s+(?:ko\\s+)?'
      '(?:$_article\\s+)?(.+)\$|'
      '^did\\s+i\\s+(lock|turn\\s+off|close)\\s+(?:$_article\\s+)?(.+)\$',
    ).firstMatch(s);
    if (homeAsk != null) {
      return make(
        IntentType.recall,
        category: MemoryCategory.homeCheck,
        item: _tidy(homeAsk.group(2) ?? homeAsk.group(4)!),
      );
    }

    // ---- Item location question ----
    final where = RegExp(
      r'^(?:nasaan|nasan|asan|saan|where)\s+(?:na\s+)?(?:po\s+)?(?:ba\s+)?'
      r'(?:is\s+|are\s+|did\s+i\s+put\s+)?'
      r'(?:ko\s+(?:inilagay|nilagay|iniwan|itinago|tinago)\s+)?'
      '(?:$_article\\s+)?(.+)\$',
    ).firstMatch(s);
    if (where != null) {
      return make(
        IntentType.recall,
        category: MemoryCategory.itemLocation,
        item: _tidy(where.group(1)!),
      );
    }

    // ---- Other recall questions ----
    final ask = RegExp(
      r'^(?:ano|anong|kailan|sino|what|when|who)\s+(?:po\s+)?(?:ba\s+)?'
      r'(?:ang\s+|yung\s+|is\s+|was\s+|the\s+)?(.+)$',
    ).firstMatch(s);
    if (ask != null) {
      return make(IntentType.recall, item: _tidy(ask.group(1)!));
    }

    // ---- Saves ----
    final remember = RegExp(
      r'^(?:tandaan|alalahanin|itala|remember)\s*(?:mo|nyo|ninyo)?\s*(?:po)?'
      r'\s*(?:na|that)?\s+(.+)$',
    ).firstMatch(s);
    final body = remember?.group(1) ?? s;

    final location = _location(body);
    if (location != null) {
      return make(
        IntentType.saveItemLocation,
        item: location.item,
        place: location.place,
      );
    }

    final home = _homeCheck(body);
    if (home != null) {
      return make(
        IntentType.saveHomeCheck,
        item: home.item,
        content: home.state,
      );
    }

    if (remember != null) {
      if (RegExp(r'\b(sabi|sinabi|sinabihan|said|told)\b').hasMatch(body)) {
        return make(IntentType.saveConversationNote, content: _tidyNote(body));
      }
      final info = RegExp(r'^(?:ang\s+)?(.+?)\s+(?:ay|is|are)\s+(.+)$')
          .firstMatch(body);
      if (info != null) {
        return make(
          IntentType.savePersonalInfo,
          item: _tidy(info.group(1)!),
          content: _tidyNote(info.group(2)!),
        );
      }
      if (_isActionTask(body)) {
        final when = _dates.parseWhen(body, now: now);
        final title = _reminderTitle(body);
        return make(
          IntentType.setReminder,
          dateTime: when?.hasTime == true || when?.hasDate == true
              ? when!.dateTime
              : null,
          content: title,
        );
      }
      return make(IntentType.saveConversationNote, content: _tidyNote(body));
    }

    return make(IntentType.unknown);
  }

  /// The reminder type a reminder's words suggest.
  static ReminderType reminderTypeFor(String text) {
    final s = text.toLowerCase();
    if (RegExp(r'\b(gamot|uminom|inumin|medicine|tableta)\b').hasMatch(s)) {
      return ReminderType.medicine;
    }
    if (RegExp(
      r'\b(check-?up|doktor|doctor|appointment|balik|konsulta|'
      r'clinic|ospital|hospital)\b',
    ).hasMatch(s)) {
      return ReminderType.appointment;
    }
    if (RegExp(r'\b(bayad|bayaran|bill|singil|meralco|tubig|kuryente)\b')
        .hasMatch(s)) {
      return ReminderType.bill;
    }
    if (RegExp(r'\b(pinto|kalan|gripo|ilaw|plantsa|gasul|stove|door)\b')
        .hasMatch(s)) {
      return ReminderType.homeCheck;
    }
    return ReminderType.custom;
  }

  // ---- Helpers ----

  ({String item, String place})? _location(String body) {
    final putIt = RegExp(
      r'^(?:inilagay|nilagay|iniwan|itinago|tinago|i\s+put|i\s+left)\s+'
      r'(?:ko\s+)?(?:na\s+)?(?:po\s+)?'
      '(?:$_article\\s+)?(.+?)\\s+(?:sa|in|on|under|at)\\s+(.+)\$',
    ).firstMatch(body);
    if (putIt != null) {
      return (item: _tidy(putIt.group(1)!), place: _tidy(putIt.group(2)!));
    }
    final placeFirst = RegExp(
      r'^(?:nasa|nandoon\s+sa|nandiyan\s+sa|nakalagay\s+sa)\s+(.+?)\s+'
      '$_article\\s+(.+)\$',
    ).firstMatch(body);
    if (placeFirst != null) {
      return (
        item: _tidy(placeFirst.group(2)!),
        place: _tidy(placeFirst.group(1)!),
      );
    }
    final itemFirst = RegExp(
      '^(?:$_article\\s+)?(.+?)\\s+(?:ay\\s+)?(?:po\\s+)?'
      r'(?:nasa|nandoon\s+sa|nandiyan\s+sa|nakalagay\s+sa|is\s+(?:in|on|under|at)|'
      r'are\s+(?:in|on|under|at))\s+(.+)$',
    ).firstMatch(body);
    if (itemFirst != null) {
      return (
        item: _tidy(itemFirst.group(1)!),
        place: _tidy(itemFirst.group(2)!),
      );
    }
    return null;
  }

  ({String item, String state})? _homeCheck(String body) {
    final stateFirst = RegExp(
      '^(?:na\\s+)?($_lockWords)\\s+(?:ko\\s+)?(?:na\\s+)?(?:po\\s+)?'
      '(?:$_article\\s+)?(.+)\$',
    ).firstMatch(body);
    if (stateFirst != null) {
      return (
        item: _tidy(stateFirst.group(2)!),
        state: _state(stateFirst.group(1)!),
      );
    }
    final itemFirst = RegExp(
      '^(?:$_article\\s+)?(.+?)\\s+(?:ay\\s+)?(?:na\\s+)?(?:po\\s+)?'
      '($_lockWords)(?:\\s+(?:na|ko|ko\\s+na))?(?:\\s+po)?\$',
    ).firstMatch(body);
    if (itemFirst != null) {
      return (
        item: _tidy(itemFirst.group(1)!),
        state: _state(itemFirst.group(2)!),
      );
    }
    final i = RegExp(
      r'^i\s+(locked|turned\s+off|closed)\s+(?:the\s+|my\s+)?(.+)$',
    ).firstMatch(body);
    if (i != null) {
      return (item: _tidy(i.group(2)!), state: _state(i.group(1)!));
    }
    return null;
  }

  /// "naka-lock", "nakasara" or "napatay".
  static String _state(String word) {
    final w = word.toLowerCase();
    if (w.contains('lock')) return 'naka-lock';
    if (w.contains('sara') || w.contains('close')) return 'nakasara';
    return 'napatay';
  }

  /// Extracts a clean reminder task from a phrase or follow-up reply, removing
  /// dates, times, and leading/trailing connector words. Returns empty string
  /// when no task was stated.
  static String extractReminderTask(String text) {
    final cleaned = _clean(text).replaceFirst(
      RegExp(
        r'^(?:(?:mali|hindi|ay)\s+)?'
        r'(?:(?:mag-?)?paalala|paalalahanan|ipaalala|ipapaalala|pakipaalala|'
        r'pakitandaan|tandaan|alalahanin|remind|remember)\b'
        r'(?:\s+(?:mo|nyo|ninyo|me))?(?:\s+po)?(?:\s+(?:ako|sa\s+akin))?'
        r'(?:\s+(?:na|to|para|that))?\s*',
      ),
      '',
    );
    return _reminderTitle(cleaned);
  }

  static bool _isActionTask(String body) {
    // Imperative / future task phrases under "Tandaan mo ..." (e.g.
    // "Tandaan mo bumili ng gamot", "Tandaan mo magbayad ng kuryente").
    if (RegExp(r'\b(kanina|kahapon|noong|nung|yesterday)\b').hasMatch(body)) {
      return false;
    }
    return RegExp(
      r'^(?:bumili|bibili|bili|uminom|iinom|inumin|magbayad|bayaran|'
      r'babayaran|tawagan|tatawagan|tumawag|pumunta|pupunta|puntahan|'
      r'magpa-?check-?up|magpacheckup|kailangan\s+ko(?:ng)?|kunin|kukunin|'
      r'dalhin|dadalhin|magluto|isara|patayin|i-?check|check|'
      r'to\s+)?'
      r'(?:bumili|bibili|uminom|iinom|inumin|magbayad|bayaran|babayaran|'
      r'tawagan|tatawagan|tumawag|pumunta|pupunta|puntahan|magpa-?check-?up|'
      r'magpacheckup|kailangan\s+ko(?:ng)?|kunin|kukunin|dalhin|dadalhin|'
      r'magluto|isara|patayin|i-?check|buy|take|call|pay|go\s+to|visit|'
      r'need\s+to|have\s+to)\b',
    ).hasMatch(body);
  }

  static String _reminderTitle(String rest) {
    var t = rest
        .replaceAll(
          RegExp(
            r'\b(bukas|mamaya|mamayang|ngayon|ngayong|sa\s+makalawa|makalawa|'
            r'tomorrow|today|tonight|next\s+week|sa\s+susunod\s+na\s+linggo)\b',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(?:ng\s+|sa\s+|nang\s+|at\s+)?alas[-\s]*\S+'
            r'(?:\s+(?:y\s*medya|imedya|y\s*kinse|kinse))?'
            r'(?:\s+(?:ng|sa)\s+(?:umaga|tanghali|hapon|gabi|madaling\s+araw))?',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(?:ng\s+|sa\s+|nang\s+|at\s+)?\d{1,2}(?::\d{2})?\s*'
            r'(?:a\.?\s?m\.?|p\.?\s?m\.?)\b',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(r'\b(?:ng\s+|sa\s+|nang\s+|at\s+)?\d{1,2}:\d{2}\b'),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(?:sa\s+|ngayong\s+|this\s+|next\s+|on\s+)?'
            r'(lunes|martes|miyerkules|miyerkoles|huwebes|biyernes|sabado|'
            r'linggo|monday|tuesday|wednesday|thursday|friday|saturday|sunday)\b',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(?:ng|sa|nang)\s+(umaga|tanghali|hapon|gabi|madaling\s+araw)\b',
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\b(na\s+lang|nalang|pala|muna)\b'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    for (var i = 0; i < 3; i++) {
      t = t
          .replaceFirst(
            RegExp(r'^(?:ng|sa|nang|at|na|to|para|that|po|lang|ay|mali)\b\s*'),
            '',
          )
          .replaceFirst(
            RegExp(r'\s*\b(?:ng|sa|nang|at|na|to|para|that|po|lang|pala)$'),
            '',
          )
          .trim();
    }
    t = _tidy(t);
    if (t == 'paalala' || t == 'reminder') return '';
    return t;
  }

  static bool _isGenericMedicine(String? name) =>
      name == null ||
      RegExp(r'^(gamot|gamot ko|medicine|meds|my medicine|maintenance)$')
          .hasMatch(name);

  /// Lower case, punctuation removed (hyphens kept), "Lai," removed.
  static String _clean(String text) {
    var s = text
        .toLowerCase()
        .replaceAll('’', "'")
        .replaceAll(RegExp(r"[^\p{L}\p{N}\s'\-:]", unicode: true), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    s = s.replaceFirst(RegExp(r'^(?:hoy\s+|hi\s+|hello\s+)?lai\b[\s,]*'), '');
    s = s.replaceFirst(RegExp(r'^(?:po\s+)'), '');
    return s.trim();
  }

  /// Removes leading articles and trailing fillers: "yung salamin ko po" ->
  /// "salamin".
  static String _tidy(String text) {
    var t = text.trim();
    for (var i = 0; i < 3; i++) {
      t = t
          .replaceFirst(RegExp('^$_article\\s+'), '')
          .replaceFirst(RegExp(r'\s+(?:ko|po|natin|ko\s+po|na|pala|ba)$'), '')
          .trim();
    }
    return t;
  }

  /// Notes keep their words; only the trailing "po" goes.
  static String _tidyNote(String text) =>
      text.trim().replaceFirst(RegExp(r'\s+po$'), '');

  static String? _blankToNull(String? value) {
    final t = value?.trim();
    return (t == null || t.isEmpty) ? null : t;
  }
}
