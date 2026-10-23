import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../calendar/presentation/calendar_providers.dart';
import '../../event_comments/presentation/event_detail_sheet.dart';
import '../../expenses/presentation/expense_form_dialog.dart';
import '../../expenses/presentation/expenses_providers.dart';
import '../../family/presentation/family_providers.dart';
import '../../shopping/presentation/shopping_form_dialog.dart';
import '../../shopping/presentation/shopping_providers.dart';
import '../../tasks/presentation/task_form_dialog.dart';
import '../../tasks/presentation/tasks_providers.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool _matches(String? value) {
    if (_query.trim().isEmpty) return false;
    return (value ?? '').toLowerCase().contains(_query.trim().toLowerCase());
  }

  @override
  Widget build(BuildContext context) {
    final events = ref.watch(calendarEventsStreamProvider).valueOrNull ?? [];
    final tasks = ref.watch(tasksStreamProvider).valueOrNull ?? [];
    final shopping = ref.watch(shoppingItemsStreamProvider).valueOrNull ?? [];
    final expenses = ref.watch(expensesStreamProvider).valueOrNull ?? [];
    final members = ref.watch(familyMembersProvider).valueOrNull ?? [];

    final matchedEvents = events
        .where((e) => _matches(e.title) || _matches(e.notes))
        .toList();
    final matchedTasks = tasks
        .where((t) => _matches(t.title) || _matches(t.notes))
        .toList();
    final matchedShopping = shopping.where((i) => _matches(i.name)).toList();
    final matchedExpenses = expenses
        .where((e) => _matches(e.description))
        .toList();
    final resultCount =
        matchedEvents.length +
        matchedTasks.length +
        matchedShopping.length +
        matchedExpenses.length;

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Search')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
          children: [
            const PremiumPageTitle(
              title: 'Find anything fast',
              subtitle:
                  'Search across events, tasks, shopping items, and expenses in one place.',
            ),
            const SizedBox(height: 16),
            PremiumListCard(
              child: TextField(
                controller: _controller,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'Search events, chores, groceries, expenses',
                  prefixIcon: Icon(PhosphorIconsRegular.magnifyingGlass),
                ),
                textInputAction: TextInputAction.search,
                onChanged: (value) => setState(() => _query = value),
              ),
            ),
            const SizedBox(height: 18),
            if (_query.trim().isEmpty)
              const EmptyStatePanel(
                title: 'Type something to begin',
                body:
                    'Try a person, event name, grocery item, or expense description.',
                icon: PhosphorIconsRegular.magnifyingGlass,
              )
            else if (resultCount == 0)
              const EmptyStatePanel(
                title: 'No results',
                body:
                    'Try a shorter keyword or a different detail you remember.',
                icon: PhosphorIconsRegular.magnifyingGlass,
              )
            else ...[
              _SearchSection(
                title: 'Events',
                children: matchedEvents
                    .map(
                      (e) => _SearchRow(
                        icon: PhosphorIconsRegular.calendarBlank,
                        title: e.title,
                        subtitle: [
                          DateFormat.yMMMEd().format(e.date),
                          if (e.time != null) e.time!,
                          if (e.notes != null) e.notes!,
                        ].join(' • '),
                        onTap: () =>
                            showEventDetailSheet(context, ref, event: e),
                      ),
                    )
                    .toList(),
              ),
              _SearchSection(
                title: 'Tasks',
                children: matchedTasks
                    .map(
                      (t) => _SearchRow(
                        icon: t.isComplete
                            ? PhosphorIconsRegular.checkCircle
                            : PhosphorIconsRegular.checkSquareOffset,
                        title: t.title,
                        subtitle: [
                          if (t.dueDate != null)
                            DateFormat.yMMMd().format(t.dueDate!),
                          t.priority.name,
                          if (t.notes != null) t.notes!,
                        ].join(' • '),
                        onTap: () => showTaskFormDialog(
                          context,
                          ref,
                          familyId: t.familyId,
                          existing: t,
                        ),
                      ),
                    )
                    .toList(),
              ),
              _SearchSection(
                title: 'Shopping',
                children: matchedShopping
                    .map(
                      (i) => _SearchRow(
                        icon: i.isPurchased
                            ? PhosphorIconsRegular.shoppingCartSimple
                            : PhosphorIconsRegular.shoppingBagOpen,
                        title: i.name,
                        subtitle: '${i.category.name} • x${i.quantity}',
                        onTap: () => showShoppingFormDialog(
                          context,
                          ref,
                          familyId: i.familyId,
                          existing: i,
                        ),
                      ),
                    )
                    .toList(),
              ),
              _SearchSection(
                title: 'Expenses',
                children: matchedExpenses
                    .map(
                      (e) => _SearchRow(
                        icon: PhosphorIconsRegular.receipt,
                        title: e.description,
                        subtitle: DateFormat.yMMMd().format(e.createdAt),
                        trailing: Text('₹${e.amount.toStringAsFixed(2)}'),
                        onTap: members.isEmpty
                            ? null
                            : () => showExpenseFormDialog(
                                context,
                                ref,
                                familyId: e.familyId,
                                members: members,
                                existing: e,
                              ),
                      ),
                    )
                    .toList(),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SearchSection extends StatelessWidget {
  const _SearchSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: PremiumListCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: kinlyMist,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 18, color: kinlyGreenDeep),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
      ),
    );
  }
}
