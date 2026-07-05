import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../activity/domain/activity_entry.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/notification_preferences_repository.dart';

/// A group of related [ActivityActionType] values shown as a single toggle
/// row in the notification settings screen (e.g. all event-related types
/// under one "Events" switch).
class NotificationCategory {
  const NotificationCategory({
    required this.key,
    required this.label,
    required this.subtitle,
    required this.actionTypes,
  });

  /// Stable identifier used as the `activity_type` column value in Supabase
  /// for this grouped category.
  final String key;
  final String label;
  final String subtitle;
  final List<ActivityActionType> actionTypes;
}

const notificationCategories = [
  NotificationCategory(
    key: 'events',
    label: 'Events',
    subtitle: 'Created, updated, or commented-on calendar events',
    actionTypes: [
      ActivityActionType.eventCreated,
      ActivityActionType.eventUpdated,
      ActivityActionType.eventCommentAdded,
    ],
  ),
  NotificationCategory(
    key: 'tasks',
    label: 'Tasks',
    subtitle: 'New tasks and completions',
    actionTypes: [
      ActivityActionType.taskCreated,
      ActivityActionType.taskCompleted,
    ],
  ),
  NotificationCategory(
    key: 'shopping',
    label: 'Shopping',
    subtitle: 'Items added to or purchased from shopping lists',
    actionTypes: [
      ActivityActionType.shoppingAdded,
      ActivityActionType.shoppingPurchased,
    ],
  ),
  NotificationCategory(
    key: 'expenses',
    label: 'Expenses',
    subtitle: 'New shared expenses',
    actionTypes: [ActivityActionType.expenseAdded],
  ),
  NotificationCategory(
    key: 'chat',
    label: 'Chat',
    subtitle: 'New messages in the family group chat',
    actionTypes: [ActivityActionType.messageSent],
  ),
];

final notificationPreferencesRepositoryProvider =
    Provider<NotificationPreferencesRepository>(
      (ref) => notificationPreferencesRepository,
    );

/// Current user's per-category notification preferences, keyed by
/// [NotificationCategory.key]. A category with no row in
/// `notification_preferences` for every one of its underlying action types
/// defaults to enabled (opt-out model, not opt-in) so notifications work out
/// of the box.
final notificationPreferencesProvider = FutureProvider<Map<String, bool>>((
  ref,
) async {
  final userId = ref.watch(currentUserProvider)?.id;
  if (userId == null) return {};

  final repo = ref.watch(notificationPreferencesRepositoryProvider);
  final rows = await repo.fetchPreferences(userId);

  return {
    for (final category in notificationCategories)
      category.key: category.actionTypes.every((type) {
        final stored = rows[activityActionTypeToString(type)];
        return stored ?? true;
      }),
  };
});
