import 'validation_exception.dart';

/// The six memory categories from the concept.
enum MemoryCategory {
  itemLocation('item_location'),
  homeCheck('home_check'),
  medicineLog('medicine_log'),
  conversationNote('conversation_note'),
  personalInfo('personal_info'),
  document('document');

  const MemoryCategory(this.dbValue);
  final String dbValue;

  static MemoryCategory fromDb(String value) => values.firstWhere(
    (c) => c.dbValue == value,
    orElse: () => throw ValidationException('category', 'Unknown: $value'),
  );
}

/// Which module created the memory.
enum MemorySource {
  chat('chat'),
  basahin('basahin'),
  paalala('paalala');

  const MemorySource(this.dbValue);
  final String dbValue;

  static MemorySource fromDb(String value) => values.firstWhere(
    (s) => s.dbValue == value,
    orElse: () => throw ValidationException('source', 'Unknown: $value'),
  );
}

/// One thing the senior told Alalay (or saved from Basahin / Paalala).
///
/// Examples:
/// * item location: item = "salamin", place = "ibabaw ng ref"
/// * home check: item = "pinto", content = "naka-lock"
/// * medicine log: item = "Losartan", content = "nakainom na"
/// * conversation note: content = "Sabi ng doktor, bumalik sa Disyembre"
/// * personal info: item = "kaarawan ng apo", content = "Marso 3"
/// * document: item = "Meralco bill", content = "Amount due ₱1,250, due Nov 30"
class Memory {
  const Memory({
    this.id,
    required this.category,
    this.item,
    this.itemNormalized,
    this.place,
    this.content,
    this.eventDate,
    required this.createdAt,
    required this.source,
    this.active = true,
  });

  final int? id;
  final MemoryCategory category;
  final String? item;

  /// Lower-case, synonym-resolved form of [item] used for recall search.
  /// Filled in by `MemoryRepository` on save.
  final String? itemNormalized;
  final String? place;
  final String? content;

  /// The date the memory is about (appointment day, due date), if any.
  final DateTime? eventDate;
  final DateTime createdAt;
  final MemorySource source;

  /// False when a newer record replaced this one ("Mali, nasa ... pala").
  final bool active;

  /// Checks the per-category required fields. Throws [ValidationException].
  void validate() {
    final hasItem = DbCodec.emptyToNull(item) != null;
    final hasPlace = DbCodec.emptyToNull(place) != null;
    final hasContent = DbCodec.emptyToNull(content) != null;

    switch (category) {
      case MemoryCategory.itemLocation:
        if (!hasItem) throw const ValidationException('item', 'Item required');
        if (!hasPlace) {
          throw const ValidationException('place', 'Place required');
        }
      case MemoryCategory.homeCheck:
        if (!hasItem) throw const ValidationException('item', 'Item required');
        if (!hasContent) {
          throw const ValidationException('content', 'State required');
        }
      case MemoryCategory.medicineLog:
        if (!hasItem) {
          throw const ValidationException('item', 'Medicine name required');
        }
        if (dosePattern.hasMatch(item!) ||
            (hasContent && dosePattern.hasMatch(content!))) {
          throw const ValidationException('item', 'Doses are never stored');
        }
      case MemoryCategory.conversationNote:
      case MemoryCategory.personalInfo:
      case MemoryCategory.document:
        if (!hasItem && !hasContent) {
          throw const ValidationException('content', 'Content required');
        }
    }
  }

  Memory copyWith({
    int? id,
    MemoryCategory? category,
    String? item,
    String? itemNormalized,
    String? place,
    String? content,
    DateTime? eventDate,
    DateTime? createdAt,
    MemorySource? source,
    bool? active,
  }) {
    return Memory(
      id: id ?? this.id,
      category: category ?? this.category,
      item: item ?? this.item,
      itemNormalized: itemNormalized ?? this.itemNormalized,
      place: place ?? this.place,
      content: content ?? this.content,
      eventDate: eventDate ?? this.eventDate,
      createdAt: createdAt ?? this.createdAt,
      source: source ?? this.source,
      active: active ?? this.active,
    );
  }

  Map<String, Object?> toMap() => {
    if (id != null) 'id': id,
    'category': category.dbValue,
    'item': DbCodec.emptyToNull(item),
    'item_normalized': DbCodec.emptyToNull(itemNormalized),
    'place': DbCodec.emptyToNull(place),
    'content': DbCodec.emptyToNull(content),
    'event_date': DbCodec.fromDate(eventDate),
    'created_at': DbCodec.fromDate(createdAt),
    'source': source.dbValue,
    'active': DbCodec.fromBool(active),
  };

  factory Memory.fromMap(Map<String, Object?> map) => Memory(
    id: map['id'] as int?,
    category: MemoryCategory.fromDb(map['category'] as String),
    item: map['item'] as String?,
    itemNormalized: map['item_normalized'] as String?,
    place: map['place'] as String?,
    content: map['content'] as String?,
    eventDate: DbCodec.toDate(map['event_date']),
    createdAt: DbCodec.toDate(map['created_at'])!,
    source: MemorySource.fromDb(map['source'] as String),
    active: DbCodec.toBool(map['active']),
  );

  @override
  String toString() =>
      'Memory($id, ${category.dbValue}, item: $item, place: $place, '
      'content: $content)';
}
