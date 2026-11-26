import 'text_matcher.dart';

/// Everyday item names in Filipino, English and Taglish, grouped so that
/// "antipara", "eyeglasses" and "salamin" are the same thing.
///
/// The first word of each group is the canonical form stored in
/// `memories.item_normalized`.
class Synonyms {
  Synonyms([this._matcher = const TextMatcher()]) {
    for (final group in groups) {
      final canonical = _matcher.normalize(group.first);
      for (final word in group) {
        _toCanonical[_matcher.normalize(word)] = canonical;
      }
    }
  }

  final TextMatcher _matcher;
  final Map<String, String> _toCanonical = {};

  /// Add to this list as respondents use new words during the pilot.
  static const List<List<String>> groups = [
    [
      'salamin',
      'antipara',
      'eyeglasses',
      'glasses',
      'salamin sa mata',
      'reading glasses',
      'spectacles',
    ],
    ['susi', 'keys', 'key', 'susi ng bahay'],
    ['pitaka', 'wallet', 'pitaka ko', 'coin purse', 'purse'],
    ['bag', 'handbag', 'shoulder bag', 'bayong'],
    ['cellphone', 'phone', 'selpon', 'cp', 'telepono', 'mobile'],
    ['gamot', 'medicine', 'medisina', 'meds', 'tableta', 'pills'],
    ['payong', 'umbrella'],
    ['tsinelas', 'slippers', 'chinelas'],
    ['sapatos', 'shoes'],
    ['relo', 'watch', 'wristwatch'],
    ['pustiso', 'dentures', 'false teeth'],
    ['hearing aid', 'pandinig'],
    ['remote', 'remote control', 'remot'],
    ['charger', 'chardyer', 'pangcharge'],
    ['sumbrero', 'hat', 'cap', 'sombrero'],
    ['tungkod', 'cane', 'walking stick'],
    ['passbook', 'bankbook'],
    ['senior citizen id', 'senior id', 'osca id', 'osca'],
    ['philhealth', 'philhealth id', 'philhealth card'],
    ['resibo', 'receipt', 'resibo ng bayad'],
    ['bill', 'bayarin', 'singil', 'billing'],
    ['reseta', 'prescription'],
    ['kalan', 'stove', 'gasul', 'gas stove'],
    ['pinto', 'door', 'pintuan'],
    ['bintana', 'window'],
    ['gripo', 'faucet', 'tap'],
    ['ilaw', 'light', 'lights'],
    ['plantsa', 'flat iron', 'iron'],
    ['rice cooker', 'kaldero'],
    ['electric fan', 'bentilador', 'fan'],
  ];

  /// The canonical form of an item name.
  ///
  /// The whole phrase is looked up first ("salamin sa mata" -> "salamin");
  /// otherwise each word is mapped on its own ("yung antipara ko" ->
  /// "salamin").
  String canonicalize(String text) {
    final normalized = _matcher.normalize(text);
    if (normalized.isEmpty) return normalized;
    final whole = _toCanonical[normalized];
    if (whole != null) return whole;
    return normalized.split(' ').map((w) => _toCanonical[w] ?? w).join(' ');
  }

  /// Every normalized variant that shares [text]'s canonical form.
  Set<String> variantsOf(String text) {
    final canonical = canonicalize(text);
    return {
      canonical,
      for (final entry in _toCanonical.entries)
        if (entry.value == canonical) entry.key,
    };
  }
}
