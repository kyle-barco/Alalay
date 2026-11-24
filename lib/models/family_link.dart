import 'app_settings.dart';
import 'validation_exception.dart';

/// Kinds of daily-summary items the senior may switch on.
///
/// Item locations, practice results and scanned documents are never shared
/// and therefore have no entry here.
enum FamilyShareItem {
  /// Whether scheduled medicine reminders were answered "Oo".
  medicine('medicine'),

  /// Upcoming appointments and bills.
  appointments('appointments'),

  /// Home checks ("naka-lock ang pinto").
  homeChecks('home_checks');

  const FamilyShareItem(this.dbValue);
  final String dbValue;

  static FamilyShareItem? tryParse(String value) {
    for (final item in values) {
      if (item.dbValue == value) return item;
    }
    return null;
  }
}

/// The single family_link row: the one paired family member, both consent
/// dates and what the senior allows. The pairing itself lives in Firebase
/// Authentication; this row keeps the on-phone record of it.
class FamilyLink {
  const FamilyLink({
    this.memberName,
    this.pairingId,
    this.familyPhone,
    this.seniorConsentDate,
    this.familyConsentDate,
    this.sharedItems = const {},
    this.urgentAlertEnabled = false,
    this.familyMayAddMedicine = false,
  });

  /// How the senior calls them ("Ate Liza"). Masked before any AI call.
  final String? memberName;

  /// Firestore pairing document id; null until paired.
  final String? pairingId;

  /// The family member's mobile number: the call button and urgent SMS.
  final String? familyPhone;
  final DateTime? seniorConsentDate;
  final DateTime? familyConsentDate;
  final Set<FamilyShareItem> sharedItems;
  final bool urgentAlertEnabled;
  final bool familyMayAddMedicine;

  bool get hasPhone => DbCodec.emptyToNull(familyPhone) != null;

  /// Paired, and both people have consented.
  bool get isPaired =>
      pairingId != null &&
      seniorConsentDate != null &&
      familyConsentDate != null;

  void validate() {
    final phone = DbCodec.emptyToNull(familyPhone);
    if (phone != null && !AppSettings.isValidPhone(phone)) {
      throw const ValidationException('family_phone', 'Invalid phone number');
    }
    if (urgentAlertEnabled && phone == null) {
      throw const ValidationException(
        'urgent_alert',
        'Urgent alerts need a family number',
      );
    }
  }

  FamilyLink copyWith({
    String? memberName,
    String? pairingId,
    String? familyPhone,
    DateTime? seniorConsentDate,
    DateTime? familyConsentDate,
    Set<FamilyShareItem>? sharedItems,
    bool? urgentAlertEnabled,
    bool? familyMayAddMedicine,
  }) => FamilyLink(
    memberName: memberName ?? this.memberName,
    pairingId: pairingId ?? this.pairingId,
    familyPhone: familyPhone ?? this.familyPhone,
    seniorConsentDate: seniorConsentDate ?? this.seniorConsentDate,
    familyConsentDate: familyConsentDate ?? this.familyConsentDate,
    sharedItems: sharedItems ?? this.sharedItems,
    urgentAlertEnabled: urgentAlertEnabled ?? this.urgentAlertEnabled,
    familyMayAddMedicine: familyMayAddMedicine ?? this.familyMayAddMedicine,
  );

  static const String _separator = '|';

  Map<String, Object?> toMap() => {
    'id': 1,
    'member_name': DbCodec.emptyToNull(memberName),
    'pairing_id': pairingId,
    'family_phone': DbCodec.emptyToNull(familyPhone),
    'senior_consent_date': DbCodec.fromDate(seniorConsentDate),
    'family_consent_date': DbCodec.fromDate(familyConsentDate),
    'shared_items': sharedItems.map((i) => i.dbValue).join(_separator),
    'urgent_alert': DbCodec.fromBool(urgentAlertEnabled),
    'family_may_add_medicine': DbCodec.fromBool(familyMayAddMedicine),
  };

  factory FamilyLink.fromMap(Map<String, Object?> map) => FamilyLink(
    memberName: map['member_name'] as String?,
    pairingId: map['pairing_id'] as String?,
    familyPhone: map['family_phone'] as String?,
    seniorConsentDate: DbCodec.toDate(map['senior_consent_date']),
    familyConsentDate: DbCodec.toDate(map['family_consent_date']),
    sharedItems: ((map['shared_items'] as String?) ?? '')
        .split(_separator)
        .map(FamilyShareItem.tryParse)
        .whereType<FamilyShareItem>()
        .toSet(),
    urgentAlertEnabled: DbCodec.toBool(map['urgent_alert']),
    familyMayAddMedicine: DbCodec.toBool(map['family_may_add_medicine']),
  );
}
