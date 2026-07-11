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

enum _ActivityFilter { updates, completed, all }

bool _isCompletedAction(ActivityActionType type) =>
    type == ActivityActionType.taskCompleted ||
    type == ActivityActionType.shoppingPurchased;

class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key});

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  _ActivityFilter _filter = _ActivityFilter.all;

  @override
  Widget build(BuildContext context) {
    final activityAsync = ref.watch(fullActivityStreamProvider);

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Activity')),
      child: activityAsync.when(
        data: (allEntries) {
          final entries = switch (_filter) {
            _ActivityFilter.all => allEntries,
            _ActivityFilter.completed => allEntries
                .where((e) => _isCompletedAction(e.actionType))
                .toList(),
            _ActivityFilter.updates => allEntries
                .where((e) => !_isCompletedAction(e.actionType))
                .toList(),
          };
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              children: [
                Text(
                  'Activity',
                  style: Theme.of(context).textTheme.displayMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  'A clean feed of updates from your family calendar and shared tools.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: kinlyMuted,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    _FilterChip(
                      label: 'Updates',
                      selected: _filter == _ActivityFilter.updates,
                      onTap: () =>
                          setState(() => _filter = _ActivityFilter.updates),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Completed',
                      selected: _filter == _ActivityFilter.completed,
                      onTap: () =>
                          setState(() => _filter = _ActivityFilter.completed),
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'All',
                      selected: _filter == _ActivityFilter.all,
                      onTap: () =>
                          setState(() => _filter = _ActivityFilter.all),
                    ),
                  ],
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

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: 200.ms,
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kinlyGreen : kinlyMist,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: selected ? Colors.white : kinlyInk,
            fontWeight: FontWeight.w700,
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
    final completed = _isCompletedAction(item.actionType);
    return PremiumListCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: completed ? kinlySage : kinlyMist,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              completed
                  ? PhosphorIconsFill.checkCircle
                  : iconForActivityAction(item.actionType),
              color: completed ? kinlyOlive : kinlyGreenDeep,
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
