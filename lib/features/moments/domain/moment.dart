/// Given the target month/day and whether the moment recurs yearly, returns
/// the next occurrence date relative to [now]. Pure function, unit-testable.
///
/// For non-recurring moments, simply returns [target] unchanged.
/// For recurring moments, rolls the year forward until the month/day falls
/// on or after [now] (so a birthday that already passed this year jumps to
/// next year).
DateTime nextOccurrence(DateTime target, bool recurring, DateTime now) {
  if (!recurring) return target;

  final today = DateTime(now.year, now.month, now.day);
  var candidate = DateTime(now.year, target.month, target.day);
  if (candidate.isBefore(today)) {
    candidate = DateTime(now.year + 1, target.month, target.day);
  }
  return candidate;
}

class Moment {
  const Moment({
    required this.id,
    required this.familyId,
    required this.title,
    required this.icon,
    required this.targetDate,
    required this.recurring,
    this.createdBy,
    this.taggedMemberId,
    this.customMessage,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String title;
  final String icon;
  final DateTime targetDate;
  final bool recurring;
  final String? createdBy;

  /// Family member this moment is about (e.g. whose birthday it is), so a
  /// custom message can be shown/reminded for them on the day.
  final String? taggedMemberId;

  /// Custom message to show instead of the generic reminder text, e.g.
  /// "Happy Birthday!!".
  final String? customMessage;

  final DateTime createdAt;

  factory Moment.fromMap(Map<String, dynamic> map) {
    return Moment(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      title: map['title'] as String,
      icon: map['icon'] as String? ?? '🎉',
      targetDate: DateTime.parse(map['target_date'] as String),
      recurring: map['recurring'] as bool? ?? false,
      createdBy: map['created_by'] as String?,
      taggedMemberId: map['tagged_member_id'] as String?,
      customMessage: map['custom_message'] as String?,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'title': title,
      'icon': icon,
      'target_date': _dateOnly(targetDate),
      'recurring': recurring,
      'created_by': createdBy,
      'tagged_member_id': taggedMemberId,
      'custom_message': customMessage,
    };
  }

  static String _dateOnly(DateTime date) {
    return '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';
  }
}
