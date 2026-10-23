import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/undo_dismissible.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/expense.dart';
import 'expense_form_dialog.dart';
import 'expenses_providers.dart';

class ExpensesScreen extends ConsumerStatefulWidget {
  const ExpensesScreen({super.key});

  @override
  ConsumerState<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends ConsumerState<ExpensesScreen> {
  final Set<String> _pendingDeleteIds = {};

  @override
  Widget build(BuildContext context) {
    final expensesAsync = ref.watch(expensesStreamProvider);
    final membership = ref.watch(myMembershipProvider).valueOrNull;
    final members = ref.watch(familyMembersProvider).valueOrNull ?? [];
    final memberNames = {for (final m in members) m.id: m.displayName};
    final balances = ref.watch(memberBalancesProvider);
    final settlements = computeSettlements(balances);

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Expenses')),
      child: expensesAsync.when(
        data: (allExpenses) {
          final expenses = allExpenses
              .where((e) => !_pendingDeleteIds.contains(e.id))
              .toList();
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              children: [
                const PremiumPageTitle(
                  title: 'Shared family spending',
                  subtitle:
                      'Track who paid, what is owed, and the quickest way to settle up.',
                ),
                const SizedBox(height: 16),
                if (balances.isNotEmpty)
                  _BalancesCard(balances: balances, memberNames: memberNames),
                if (settlements.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _SettleUpCard(
                    settlements: settlements,
                    memberNames: memberNames,
                  ),
                ],
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'History',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    if (membership != null && members.isNotEmpty)
                      TextButton(
                        onPressed: () => showExpenseFormDialog(
                          context,
                          ref,
                          familyId: membership.familyId,
                          members: members,
                        ),
                        child: const Text('Add expense'),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                if (expenses.isEmpty)
                  const EmptyStatePanel(
                    title: 'No expenses yet',
                    body:
                        'The first grocery run, school fee, or fuel bill will show up here.',
                    icon: PhosphorIconsRegular.receipt,
                  )
                else
                  ...expenses.reversed.map(
                    (expense) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _ExpenseTile(
                        expense: expense,
                        payerName: memberNames[expense.paidBy] ?? 'Unknown',
                        onTap: (membership == null || members.isEmpty)
                            ? null
                            : () => showExpenseFormDialog(
                                context,
                                ref,
                                familyId: membership.familyId,
                                members: members,
                                existing: expense,
                              ),
                        onSwipeDelete: () {
                          setState(() => _pendingDeleteIds.add(expense.id));
                        },
                        onConfirmedDelete: () {
                          ref
                              .read(expensesRepositoryProvider)
                              .deleteExpense(expense.id);
                        },
                        onUndoDelete: () {
                          if (mounted) {
                            setState(
                              () => _pendingDeleteIds.remove(expense.id),
                            );
                          }
                        },
                      ),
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
              onPressed: () => ref.invalidate(expensesStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _SettleUpCard extends StatelessWidget {
  const _SettleUpCard({required this.settlements, required this.memberNames});

  final List<Settlement> settlements;
  final Map<String, String> memberNames;

  String _summaryText() {
    return settlements
        .map(
          (s) =>
              '${memberNames[s.fromMemberId] ?? 'Unknown'} pays ${memberNames[s.toMemberId] ?? 'Unknown'} '
              '₹${s.amount.toStringAsFixed(2)}',
        )
        .join('\n');
  }

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: PremiumSectionTitle(
                  title: 'Settle up',
                  subtitle: 'Minimal payments to make everyone even again.',
                ),
              ),
              IconButton(
                onPressed: () => Share.share(_summaryText()),
                icon: const Icon(PhosphorIconsRegular.shareNetwork),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ...settlements.map(
            (settlement) => Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  const Icon(
                    PhosphorIconsRegular.arrowBendRightDown,
                    color: kinlyGreenDeep,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${memberNames[settlement.fromMemberId] ?? 'Unknown'} pays '
                      '${memberNames[settlement.toMemberId] ?? 'Unknown'}',
                    ),
                  ),
                  Text(
                    '₹${settlement.amount.toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalancesCard extends StatelessWidget {
  const _BalancesCard({required this.balances, required this.memberNames});

  final Map<String, double> balances;
  final Map<String, String> memberNames;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PremiumSectionTitle(
            title: 'Net balances',
            subtitle: 'Who has covered more and who still owes into the pool.',
          ),
          const SizedBox(height: 10),
          ...balances.entries.map((entry) {
            final name = memberNames[entry.key] ?? 'Unknown';
            final value = entry.value;
            final isPositive = value >= 0;
            return Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Expanded(child: Text(name)),
                  Text(
                    isPositive
                        ? '+₹${value.toStringAsFixed(2)}'
                        : '-₹${value.abs().toStringAsFixed(2)}',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: isPositive
                          ? kinlyGreenDeep
                          : const Color(0xFFC95F5F),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _ExpenseTile extends ConsumerWidget {
  const _ExpenseTile({
    required this.expense,
    required this.payerName,
    required this.onTap,
    required this.onSwipeDelete,
    required this.onConfirmedDelete,
    required this.onUndoDelete,
  });

  final Expense expense;
  final String payerName;
  final VoidCallback? onTap;
  final VoidCallback onSwipeDelete;
  final VoidCallback onConfirmedDelete;
  final VoidCallback onUndoDelete;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete expense?'),
        content: Text(
          '"${expense.description}" will be removed for everyone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    onSwipeDelete();
    onConfirmedDelete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myMembership = ref.watch(myMembershipProvider).valueOrNull;
    final canDelete =
        expense.createdBy == null ||
        expense.createdBy == myMembership?.id ||
        myMembership?.role == MemberRole.admin;

    final card = PremiumListCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          onLongPress: canDelete ? () => _confirmDelete(context) : null,
          child: Padding(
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
                child: const Icon(
                  PhosphorIconsRegular.receipt,
                  color: kinlyGreenDeep,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expense.description,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Paid by $payerName • ${expense.splitType.name} split • ${DateFormat.yMMMd().format(expense.createdAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '₹${expense.amount.toStringAsFixed(2)}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ],
          ),
        ),
        ),
    );

    if (!canDelete) return card;

    return UndoDismissible(
      dismissibleKey: ValueKey(expense.id),
      message: 'Expense deleted.',
      onDismissedImmediately: onSwipeDelete,
      onConfirmedDismiss: onConfirmedDelete,
      onUndo: onUndoDelete,
      child: card,
    );
  }
}
