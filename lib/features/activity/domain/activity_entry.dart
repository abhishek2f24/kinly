enum ActivityActionType {
  taskCreated,
  taskCompleted,
  shoppingAdded,
  shoppingPurchased,
  expenseAdded,
  eventCreated,
  eventUpdated,
  eventCommentAdded,
  messageSent,
}

const _actionTypeToString = {
  ActivityActionType.taskCreated: 'task_created',
  ActivityActionType.taskCompleted: 'task_completed',
  ActivityActionType.shoppingAdded: 'shopping_added',
  ActivityActionType.shoppingPurchased: 'shopping_purchased',
  ActivityActionType.expenseAdded: 'expense_added',
  ActivityActionType.eventCreated: 'event_created',
  ActivityActionType.eventUpdated: 'event_updated',
  ActivityActionType.eventCommentAdded: 'event_comment_added',
  ActivityActionType.messageSent: 'message_sent',
};

String activityActionTypeToString(ActivityActionType type) =>
    _actionTypeToString[type]!;

ActivityActionType activityActionTypeFromString(String value) {
  return _actionTypeToString.entries
      .firstWhere(
        (e) => e.value == value,
        orElse: () => _actionTypeToString.entries.first,
      )
      .key;
}

class ActivityEntry {
  const ActivityEntry({
    required this.id,
    required this.familyId,
    this.actorMemberId,
    required this.actionType,
    required this.summary,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String? actorMemberId;
  final ActivityActionType actionType;
  final String summary;
  final DateTime createdAt;

  factory ActivityEntry.fromMap(Map<String, dynamic> map) {
    return ActivityEntry(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      actorMemberId: map['actor_member_id'] as String?,
      actionType: activityActionTypeFromString(map['action_type'] as String),
      summary: map['summary'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'actor_member_id': actorMemberId,
      'action_type': activityActionTypeToString(actionType),
      'summary': summary,
    };
  }
}
