import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/local_reminders.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../activity/domain/activity_entry.dart';
import '../../auth/presentation/auth_providers.dart';
import 'notification_providers.dart';

class NotificationSettingsScreen extends ConsumerWidget {
  const NotificationSettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferencesAsync = ref.watch(notificationPreferencesProvider);

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Notifications')),
      child: preferencesAsync.when(
        data: (preferences) => SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
            children: [
              const PremiumPageTitle(
                title: 'Stay in the loop',
                subtitle:
                    'Choose which family activity sends you a notification.',
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await LocalReminders.instance.scheduleReminder(
                    id: 999999,
                    title: 'Test notification',
                    body: "If you see this, notifications are working on this device.",
                    scheduledDate: DateTime.now(),
                  );
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Test notification sent — it should appear within a few seconds.',
                      ),
                    ),
                  );
                },
                icon: const Icon(PhosphorIconsRegular.bellRinging),
                label: const Text('Send test notification'),
              ),
              const SizedBox(height: 16),
              PremiumListCard(
                child: _AllNotificationsRow(preferences: preferences),
              ),
              const SizedBox(height: 18),
              const PremiumSectionTitle(
                title: 'Categories',
                subtitle: 'Fine-tune notifications for each activity type.',
              ),
              const SizedBox(height: 10),
              PremiumListCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (
                      var i = 0;
                      i < notificationCategories.length;
                      i++
                    ) ...[
                      _CategorySettingRow(
                        category: notificationCategories[i],
                        enabled: preferences[notificationCategories[i].key] ?? true,
                      ),
                      if (i != notificationCategories.length - 1)
                        const Divider(height: 1),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: EmptyStatePanel(
            title: 'Something went wrong',
            body: 'Please check your connection and try again.',
            icon: PhosphorIconsRegular.warning,
            action: TextButton(
              onPressed: () => ref.invalidate(notificationPreferencesProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _AllNotificationsRow extends ConsumerWidget {
  const _AllNotificationsRow({required this.preferences});

  final Map<String, bool> preferences;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allEnabled =
        preferences.isNotEmpty && preferences.values.every((v) => v);

    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      value: allEnabled,
      activeThumbColor: kinlyGreen,
      title: Text('All notifications', style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(
        'Quickly turn every category on or off',
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onChanged: (value) async {
        final userId = ref.read(currentUserProvider)?.id;
        if (userId == null) return;

        final repo = ref.read(notificationPreferencesRepositoryProvider);
        for (final category in notificationCategories) {
          for (final type in category.actionTypes) {
            await repo.setPreference(
              userId,
              activityActionTypeToString(type),
              value,
            );
          }
        }
        ref.invalidate(notificationPreferencesProvider);
      },
    );
  }
}

class _CategorySettingRow extends ConsumerWidget {
  const _CategorySettingRow({required this.category, required this.enabled});

  final NotificationCategory category;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SwitchListTile(
      value: enabled,
      activeThumbColor: kinlyGreen,
      title: Text(category.label, style: Theme.of(context).textTheme.titleMedium),
      subtitle: Text(
        category.subtitle,
        style: Theme.of(context).textTheme.bodySmall,
      ),
      onChanged: (value) async {
        final userId = ref.read(currentUserProvider)?.id;
        if (userId == null) return;

        final repo = ref.read(notificationPreferencesRepositoryProvider);
        for (final type in category.actionTypes) {
          await repo.setPreference(
            userId,
            activityActionTypeToString(type),
            value,
          );
        }
        ref.invalidate(notificationPreferencesProvider);
      },
    );
  }
}
