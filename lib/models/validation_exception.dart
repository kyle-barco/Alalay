/// Thrown by model `validate()` methods when an entity breaks a business rule.
///
/// Repositories call `validate()` before every write, so invalid data never
/// reaches SQLite.
class ValidationException implements Exception {
  const ValidationException(this.field, this.message);

  final String field;
  final String message;

  @override
  String toString() => 'ValidationException($field): $message';
}

/// Helpers shared by the entity `toMap` / `fromMap` methods.
///
/// Dates are stored as milliseconds since the epoch (INTEGER columns) so they
/// sort and index correctly; booleans are stored as 0/1.
abstract final class DbCodec {
  static int? fromDate(DateTime? value) => value?.millisecondsSinceEpoch;

  static DateTime? toDate(Object? value) =>
      value == null ? null : DateTime.fromMillisecondsSinceEpoch(value as int);

  static int fromBool(bool value) => value ? 1 : 0;

  static bool toBool(Object? value) => value == 1 || value == true;

  static String? emptyToNull(String? value) {
    final trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }
}

/// Finds a dose in free text (for example "500 mg", "2 tableta",
/// "dalawang tableta"). Number words matter: Tagalog speech-to-text writes
/// small numbers as words.
///
/// Alalay never stores or speaks a dose, so models reject titles and
/// medicine names that contain one.
final RegExp dosePattern = RegExp(
  r'\b(?:\d+(?:[.,]\d+)?\s*|(?:isa|isang|dalawa|dalawang|tatlo|tatlong|apat|kalahati|kalahating|one|two|three|half)\s+(?:na\s+)?)'
  r'(mg|mcg|ml|g|iu|units?|tablets?|tableta|tabs?|capsules?|kapsula|caps?|drops?|patak|kutsara|kutsarita|tsp|tbsp)\b',
  caseSensitive: false,
);
