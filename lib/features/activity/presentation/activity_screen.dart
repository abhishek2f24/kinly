import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/relative_time.dart';
import '../../../core/theme.dart';
import '../domain/activity_entry.dart';
import 'activity_providers.dart';

IconData iconForActivityAction(ActivityActionType type) {
  switch (type) {
    case ActivityActionType.taskCreated:
      return PhosphorIconsRegular.checkSquareOffset;
    case ActivityActionType.taskCompleted:
      return PhosphorIconsRegular.checkCircle;
    case ActivityActionType.shoppingAdded:
      return PhosphorIconsRegular.shoppingBagOpen;
    case ActivityActionType.shoppingPurchased:
      return PhosphorIconsRegular.shoppingCartSimple;
    case ActivityActionType.expenseAdded:
      return PhosphorIconsRegular.receipt;
    case ActivityActionType.eventCreated:
      return PhosphorIconsRegular.calendarPlus;
    case ActivityActionType.eventUpdated:
      return PhosphorIconsRegular.pencilSimple;
    case ActivityActionType.eventCommentAdded:
      return PhosphorIconsRegular.chatCircleDots;
    case ActivityActionType.messageSent:
      return PhosphorIconsRegular.chatCircleDots;
  }
}

class ActivityScreen extends ConsumerWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityAsync = ref.watch(fullActivityStreamProvider);

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Activity')),
      child: activityAsync.when(
        data: (entries) {
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              children: [
                const PremiumPageTitle(
                  title: 'What changed recently',
                  subtitle:
                      'A clean feed of updates from your family calendar and shared tools.',
                ),
                const SizedBox(height: 18),
                if (entries.isEmpty)
                  const EmptyStatePanel(
                    title: 'Nothing yet',
                    body: 'Changes from your family will appear here.',
                    icon: PhosphorIconsRegular.sparkle,
                  )
                else
                  ...entries.asMap().entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ActivityRow(item: entry.value)
                          .animate(
                            delay: Duration(milliseconds: 18 * entry.key),
                          )
                          .fadeIn(duration: 180.ms)
                          .slideY(begin: 0.08, end: 0),
                    ),
                  ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: EmptyStatePanel(
            title: 'Something went wrong',
            body: 'Please check your connection and try again.',
            icon: PhosphorIconsRegular.warning,
            action: TextButton(
              onPressed: () => ref.invalidate(fullActivityStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  const _ActivityRow({required this.item});

  final ActivityEntry item;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: kinlyMist,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              iconForActivityAction(item.actionType),
              color: kinlyGreenDeep,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.summary,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRelativeTime(item.createdAt),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
