import '../../models/detected_date.dart';
import '../../models/scanned_document.dart';
import 'date_parser.dart';
import 'text_matcher.dart';

/// A peso amount on a document and the label next to it.
class AmountMatch {
  const AmountMatch({
    required this.amount,
    required this.line,
    required this.isAmountDue,
  });

  final double amount;

  /// The OCR line it came from, read word for word in the answer.
  final String line;

  /// The line says "Amount Due", "Total Amount Due", "Total" or "Babayaran".
  final bool isAmountDue;
}

/// What the senior asked about a document, by keyword.
enum DocumentQuestion { amount, dueDate, checkup, expiry, unknown }

/// An offline answer: the line quoted from the document.
class DocumentAnswer {
  const DocumentAnswer({required this.kind, required this.quotedLine});

  final DocumentQuestion kind;

  /// The document's own line. Answers only ever quote the document.
  final String quotedLine;
}

/// The short summary "I-save ito" stores as a document memory.
class DocumentSummary {
  const DocumentSummary({
    required this.title,
    required this.content,
    this.date,
  });

  /// A short name for the document (its first meaningful line).
  final String title;

  /// Key fields: the amount due and the labeled date, or the first lines.
  final String content;

  /// The main date (due date, check-up), if one was found.
  final DateTime? date;
}

/// Offline rules for Basahin: labeled dates, amounts, medicine labels,
/// keyword answers and the save summary. Online, Gemini answers questions
/// instead, but these rules are the fallback and the summary template.
class DocumentRules {
  const DocumentRules([this._dates = const DateParser()]);

  final DateParser _dates;

  /// True when an AI [quote] really comes from [doc]: at least 70% of its
  /// words appear, in order, in one OCR line or two neighbouring lines.
  /// Only quote-in-document is checked: the reverse lets a one-word OCR
  /// line such as "P" vouch for any quote.
  bool quotesDocument(String quote, ScannedDocument doc) {
    const matcher = TextMatcher();
    final lines = doc.lines;
    for (var i = 0; i < lines.length; i++) {
      final window = i + 1 < lines.length
          ? '${lines[i].text} ${lines[i + 1].text}'
          : lines[i].text;
      if (matcher.lineCoverage(quote, window) >= 0.7) return true;
    }
    return false;
  }

  static final RegExp _dueWords = RegExp(
    r'\b(due|pay\s*before|payment\s*due|deadline|huling\s+araw|bayaran\s+bago|'
    r'babayaran\s+bago|disconnection|until|hanggang)\b',
    caseSensitive: false,
  );
  static final RegExp _checkupWords = RegExp(
    r'\b(check[\s-]?up|follow[\s-]?up|balik|bumalik|next\s+visit|'
    r'appointment|schedule|konsulta|consultation)\b',
    caseSensitive: false,
  );
  static final RegExp _expiryWords = RegExp(
    r'\b(exp\.?|expiry|expiration|expires|best\s+before|use\s+by|'
    r'use\s+before)\b',
    caseSensitive: false,
  );

  static final RegExp _amount = RegExp(
    r'(?:₱|\bphp|\bp)\.?\s*(\d{1,3}(?:,\d{3})+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?)\b|'
    r'\b(\d{1,3}(?:,\d{3})+\.\d{2}|\d+\.\d{2})\b',
    caseSensitive: false,
  );
  static final RegExp _amountDueWords = RegExp(
    r'\b(amount\s+due|total\s+amount\s+due|total\s+due|total|babayaran|'
    r'halagang\s+babayaran|kabuuan|balance)\b',
    caseSensitive: false,
  );

  static final RegExp _medicineWords = RegExp(
    r'\b(\d+\s*(mg|mcg|ml)|tablets?|capsules?|tableta|kapsula|generic\s+name|'
    r'brand\s+name|dosage|rx\s+only|take\s+\d|inumin|for\s+oral|'
    r'film[\s-]coated|syrup|suspension)\b',
    caseSensitive: false,
  );

  /// Every date in the document, labeled by the words on its own line or
  /// the line just above it.
  List<DetectedDate> detectDates(ScannedDocument doc, {required DateTime now}) {
    final result = <DetectedDate>[];
    for (var i = 0; i < doc.lines.length; i++) {
      final line = doc.lines[i].text;
      final matches = _dates.findDates(line, now: now);
      if (matches.isEmpty) continue;
      final context = i > 0 ? '${doc.lines[i - 1].text} $line' : line;
      final label = labelFor(line) ?? labelFor(context) ?? DateLabel.generic;
      final time = _dates.findTime(line);
      for (final m in matches) {
        final date = time == null
            ? m.date
            : DateTime(
                m.date.year,
                m.date.month,
                m.date.day,
                time.hour,
                time.minute,
              );
        final detected = DetectedDate(
          date: date,
          label: label,
          sourceLine: line,
          hasTime: time != null,
        );
        if (!result.contains(detected)) result.add(detected);
      }
    }
    return result;
  }

  /// The label for a line of text, or null when no label word is present.
  static DateLabel? labelFor(String text) {
    if (_expiryWords.hasMatch(text)) return DateLabel.expiry;
    if (_dueWords.hasMatch(text)) return DateLabel.dueDate;
    if (_checkupWords.hasMatch(text)) return DateLabel.checkup;
    return null;
  }

  /// Peso amounts, with "Amount Due" lines first.
  List<AmountMatch> amounts(ScannedDocument doc) {
    final result = <AmountMatch>[];
    for (var i = 0; i < doc.lines.length; i++) {
      final line = doc.lines[i].text;
      final dateSpans = _dates.findDates(line, now: DateTime(2000));
      for (final m in _amount.allMatches(line)) {
        if (dateSpans.any((d) => m.start < d.end && m.end > d.start)) continue;
        final raw = (m.group(1) ?? m.group(2))!.replaceAll(',', '');
        final value = double.tryParse(raw);
        if (value == null || value <= 0) continue;
        final previous = i > 0 ? doc.lines[i - 1].text : '';
        result.add(
          AmountMatch(
            amount: value,
            line: line,
            isAmountDue:
                _amountDueWords.hasMatch(line) ||
                (_amountDueWords.hasMatch(previous) &&
                    !_amount.hasMatch(previous)),
          ),
        );
      }
    }
    return [
      ...result.where((a) => a.isAmountDue),
      ...result.where((a) => !a.isAmountDue),
    ];
  }

  /// True when the text looks like a medicine box or label. Medicine labels
  /// are read word for word with "Ayon po sa nakasulat" and a referral.
  bool isMedicineLabel(ScannedDocument doc) =>
      _medicineWords.allMatches(doc.fullText).length >= 2;

  /// What a question is about, by keyword.
  static DocumentQuestion classify(String question) {
    final q = question.toLowerCase();
    if (RegExp(r'\b(expir\w*|exp|mag-?e-?expire|best\s+before)\b')
        .hasMatch(q)) {
      return DocumentQuestion.expiry;
    }
    if (RegExp(
      r'\b(magkano|how\s+much|halaga|amount|babayaran|bayad|total|'
      r'presyo|price)\b',
    ).hasMatch(q)) {
      return DocumentQuestion.amount;
    }
    if (RegExp(
      r'\b(check[\s-]?up|balik|bumalik|appointment|konsulta|'
      r'follow[\s-]?up)\b',
    ).hasMatch(q)) {
      return DocumentQuestion.checkup;
    }
    if (RegExp(
      r'\b(kailan|when|petsa|date|due|hanggang|deadline|'
      r'huling\s+araw)\b',
    ).hasMatch(q)) {
      return DocumentQuestion.dueDate;
    }
    return DocumentQuestion.unknown;
  }

  /// Answers simple questions offline by quoting the document's own line.
  /// Returns null when no rule finds the answer (Basahin then reads the
  /// whole text).
  DocumentAnswer? answerOffline(
    String question,
    ScannedDocument doc, {
    required DateTime now,
  }) {
    final kind = classify(question);
    switch (kind) {
      case DocumentQuestion.amount:
        final found = amounts(doc);
        if (found.isEmpty) return null;
        return DocumentAnswer(kind: kind, quotedLine: found.first.line);
      case DocumentQuestion.dueDate:
      case DocumentQuestion.checkup:
      case DocumentQuestion.expiry:
        final dates = detectDates(doc, now: now);
        if (dates.isEmpty) return null;
        final wanted = switch (kind) {
          DocumentQuestion.expiry => DateLabel.expiry,
          DocumentQuestion.checkup => DateLabel.checkup,
          _ => DateLabel.dueDate,
        };
        final match =
            dates.where((d) => d.label == wanted).firstOrNull ??
            (kind == DocumentQuestion.dueDate
                ? dates.where((d) => d.label != DateLabel.expiry).firstOrNull
                : null);
        if (match == null) return null;
        return DocumentAnswer(kind: kind, quotedLine: match.sourceLine);
      case DocumentQuestion.unknown:
        return null;
    }
  }

  /// The template summary for "I-save ito": the amount due and the main
  /// date, or the first lines when neither is found. Personal details on
  /// the document are not copied unless they are on those lines.
  DocumentSummary summarize(ScannedDocument doc, {required DateTime now}) {
    final lines = doc.lines
        .map((l) => l.text.trim())
        .where((l) => l.isNotEmpty);
    final title = lines.isEmpty ? 'Dokumento' : _clip(lines.first, 60);
    final parts = <String>[];
    final amount = amounts(doc).where((a) => a.isAmountDue).firstOrNull;
    if (amount != null) parts.add(_clip(amount.line, 80));
    final dates = detectDates(
      doc,
      now: now,
    ).where((d) => d.label != DateLabel.expiry).toList();
    final main =
        dates.where((d) => d.label != DateLabel.generic).firstOrNull ??
        dates.firstOrNull;
    if (main != null && !parts.contains(main.sourceLine)) {
      parts.add(_clip(main.sourceLine, 80));
    }
    if (parts.isEmpty) {
      parts.addAll(lines.skip(1).take(3).map((l) => _clip(l, 80)));
    }
    return DocumentSummary(
      title: title,
      content: parts.isEmpty ? title : parts.join('; '),
      date: main?.date,
    );
  }

  static final RegExp _billWords = RegExp(
    r'\b(meralco|maynilad|manila\s+water|pldt|globe|smart|converge|'
    r'billing|statement\s+of\s+account|amount\s+due|total\s+amount\s+due|'
    r'due\s+date|account\s*(no|number)|kilowatt|kwh)\b',
    caseSensitive: false,
  );
  static final RegExp _receiptWords = RegExp(
    r'\b(official\s+receipt|sales\s+invoice|vat\s+reg|tin\s*[:#]?|'
    r'cash|change|subtotal|thank\s+you\s+for\s+shopping|pos\s+receipt)\b',
    caseSensitive: false,
  );
  static final RegExp _noticeWords = RegExp(
    r'\b(barangay|municipality|city\s+of|republic\s+of\s+the\s+philippines|'
    r'notice|advisory|memorandum|announcement|paunawa|abiso|senior\s+citizen)\b',
    caseSensitive: false,
  );
  static final RegExp _formWords = RegExp(
    r'\b(application\s+form|registration\s+form|enrollment\s+form|'
    r'form\s*(no\.?|#)|applicant\s+name|please\s+fill|signature\s+over)\b',
    caseSensitive: false,
  );

  static final RegExp _phoneRegex = RegExp(
    r'(?:(?:\+?63|0)[\s.-]?9\d{2}[\s.-]?\d{3}[\s.-]?\d{4})|'
    r'(?:\(\s*0\d{1,2}\s*\)[\s.-]?\d{3,4}[\s.-]?\d{4})|'
    r'(?:\b0\d{1,2}[\s.-]\d{3,4}[\s.-]\d{4}\b)|'
    r'(?:\b(?:1800|8\d{3})[\s.-]\d{4}\b)',
  );
  static final RegExp _phoneLabel = RegExp(
    r'\b(contact(?:\s+number|\s+no\.?)?|customer\s+service|hotline|'
    r'emergency(?:\s+contact)?|tel(?:\.|ephone)?|mobile|cell(?:phone)?|'
    r'call|tawagan|numero)\b',
    caseSensitive: false,
  );

  static final RegExp _locationLabel = RegExp(
    r'\b(address|delivery\s*(?:address|location)|venue|location|lugar|'
    r'branch|office|saan)\b',
    caseSensitive: false,
  );
  static final RegExp _locationMarker = RegExp(
    r'\b(brgy\.?|barangay|st\.?|street|ave\.?|avenue|rd\.?|road|'
    r'blvd\.?|subd\.?|subdivision|city|municipality|province|'
    r'cavite|manila|quezon\s+city|makati|pasig|taguig|imus|bacoor|'
    r'dasmari[nñ]as|cebu|davao)\b',
    caseSensitive: false,
  );

  /// Extracts Philippine mobile, landline, and hotline numbers with context.
  List<CandidatePhoneNumber> phoneNumbers(ScannedDocument doc) {
    final out = <CandidatePhoneNumber>[];
    final seen = <String>{};
    for (final line in doc.lines) {
      final text = line.text.trim();
      if (text.isEmpty) continue;
      final labelMatch = _phoneLabel.firstMatch(text);
      for (final match in _phoneRegex.allMatches(text)) {
        final raw = match.group(0)!.trim();
        final digits = raw.replaceAll(RegExp(r'\D'), '');
        if (digits.length < 7) continue;
        final normalized = digits.startsWith('63') && digits.length == 12
            ? '0${digits.substring(2)}'
            : digits;
        if (!seen.add(normalized)) continue;
        out.add(
          CandidatePhoneNumber(
            raw: raw,
            normalized: normalized,
            sourceLine: text,
            label: labelMatch?.group(0),
          ),
        );
      }
    }
    return out;
  }

  /// Extracts Philippine addresses and labeled locations with context.
  List<CandidateLocation> locations(ScannedDocument doc) {
    final out = <CandidateLocation>[];
    final seen = <String>{};
    for (final line in doc.lines) {
      final text = line.text.trim();
      if (text.isEmpty) continue;
      final labelMatch = _locationLabel.firstMatch(text);
      final hasMarker = _locationMarker.hasMatch(text);
      if (labelMatch == null && !hasMarker) continue;
      if (!seen.add(text.toLowerCase())) continue;
      var extracted = text;
      if (labelMatch != null) {
        final after = text
            .substring(labelMatch.end)
            .replaceFirst(RegExp(r'^[\s:.-]+'), '');
        if (after.isNotEmpty) extracted = after;
      }
      out.add(
        CandidateLocation(
          text: extracted,
          sourceLine: text,
          label: labelMatch?.group(0),
        ),
      );
    }
    return out;
  }

  /// Classifies a [ScannedDocument] into a [DocumentType] using offline
  /// keyword rules. Returns [DocumentType.unknown] when uncertain.
  DocumentType classifyType(ScannedDocument doc) {
    if (doc.isEmpty) return DocumentType.unknown;
    if (isMedicineLabel(doc)) return DocumentType.medicineLabel;
    final text = doc.fullText;
    if (_formWords.hasMatch(text)) return DocumentType.form;
    if (_billWords.hasMatch(text)) return DocumentType.bill;
    if (_receiptWords.hasMatch(text)) return DocumentType.receipt;
    if (_noticeWords.hasMatch(text)) return DocumentType.notice;
    return DocumentType.unknown;
  }

  /// Populates [ScannedDocument.detectedType], [ScannedDocument.extractedDates],
  /// [ScannedDocument.candidateAmounts], [ScannedDocument.candidatePhoneNumbers],
  /// and [ScannedDocument.candidateLocations] offline.
  ScannedDocument normalize(ScannedDocument doc, {DateTime? now}) {
    final extracted = detectDates(doc, now: now ?? doc.capturedAt);
    final foundAmounts = amounts(doc)
        .map(
          (a) => CandidateAmount(
            amount: a.amount,
            line: a.line,
            isAmountDue: a.isAmountDue,
          ),
        )
        .toList();
    return doc.copyWith(
      detectedType: classifyType(doc),
      extractedDates: extracted,
      candidateAmounts: foundAmounts,
      candidatePhoneNumbers: phoneNumbers(doc),
      candidateLocations: locations(doc),
    );
  }

  static String _clip(String text, int max) =>
      text.length <= max ? text : '${text.substring(0, max - 1)}…';
}
