import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/undo_dismissible.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/bill.dart';
import 'bill_form_sheet.dart';
import 'bills_providers.dart';

class BillsScreen extends ConsumerStatefulWidget {
  const BillsScreen({super.key});

  @override
  ConsumerState<BillsScreen> createState() => _BillsScreenState();
}

class _BillsScreenState extends ConsumerState<BillsScreen> {
  final Set<String> _pendingDeleteIds = {};

  void _showPaymentHistorySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _PaymentHistorySheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final billsAsync = ref.watch(billsStreamProvider);
    final membership = ref.watch(myMembershipProvider).valueOrNull;

    return PremiumScaffold(
      appBar: AppBar(
        title: const Text('Bills'),
        actions: [
          IconButton(
            tooltip: 'Payment history',
            icon: const Icon(PhosphorIconsRegular.clockCounterClockwise),
            onPressed: () => _showPaymentHistorySheet(context),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showBillFormSheet(
          context,
          ref,
          familyId: membership?.familyId ?? '',
        ),
        icon: const Icon(PhosphorIconsRegular.plus),
        label: const Text('New Bill'),
      ),
      child: billsAsync.when(
        data: (allBills) {
          final visible =
              allBills.where((b) => !_pendingDeleteIds.contains(b.id)).toList()
                ..sort((a, b) => a.dueDate.compareTo(b.dueDate));

          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final soonCutoff = today.add(const Duration(days: 14));

          final dueSoon = <Bill>[];
          final later = <Bill>[];
          for (final bill in visible) {
            final due = DateTime(
              bill.dueDate.year,
              bill.dueDate.month,
              bill.dueDate.day,
            );
            if (!due.isAfter(soonCutoff)) {
              dueSoon.add(bill);
            } else {
              later.add(bill);
            }
          }

          if (visible.isEmpty) {
            return EmptyStatePanel(
              title: 'No bills yet',
              body: 'Add a bill or EMI and it will show up here.',
              icon: PhosphorIconsRegular.receipt,
              action: PremiumActionButton(
                label: 'Add Bill',
                onPressed: () => showBillFormSheet(
                  context,
                  ref,
                  familyId: membership?.familyId ?? '',
                ),
              ),
            );
          }

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 118),
              children: [
                const PremiumPageTitle(
                  title: 'Bills & EMIs',
                  subtitle: 'Stay ahead of what is due.',
                ),
                const SizedBox(height: 18),
                if (dueSoon.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'Due soon',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: kinlyGreenDeep),
                    ),
                  ),
                  ...dueSoon.map(
                    (bill) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _BillTile(
                        bill: bill,
                        today: today,
                        onTap: () => showBillFormSheet(
                          context,
                          ref,
                          familyId: bill.familyId,
                          existing: bill,
                        ),
                        onSwipeDelete: () {
                          setState(() => _pendingDeleteIds.add(bill.id));
                        },
                        onConfirmedDelete: () {
                          ref.read(billsRepositoryProvider).deleteBill(bill.id);
                        },
                        onUndoDelete: () {
                          if (mounted) {
                            setState(() => _pendingDeleteIds.remove(bill.id));
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (later.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 10),
                    child: Text(
                      'Later',
                      style: Theme.of(
                        context,
                      ).textTheme.titleMedium?.copyWith(color: kinlyGreenDeep),
                    ),
                  ),
                  ...later.map(
                    (bill) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _BillTile(
                        bill: bill,
                        today: today,
                        onTap: () => showBillFormSheet(
                          context,
                          ref,
                          familyId: bill.familyId,
                          existing: bill,
                        ),
                        onSwipeDelete: () {
                          setState(() => _pendingDeleteIds.add(bill.id));
                        },
                        onConfirmedDelete: () {
                          ref.read(billsRepositoryProvider).deleteBill(bill.id);
                        },
                        onUndoDelete: () {
                          if (mounted) {
                            setState(() => _pendingDeleteIds.remove(bill.id));
                          }
                        },
                      ),
                    ),
                  ),
                ],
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
              onPressed: () => ref.invalidate(billsStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _BillTile extends ConsumerStatefulWidget {
  const _BillTile({
    required this.bill,
    required this.today,
    required this.onTap,
    required this.onSwipeDelete,
    required this.onConfirmedDelete,
    required this.onUndoDelete,
  });

  final Bill bill;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback onSwipeDelete;
  final VoidCallback onConfirmedDelete;
  final VoidCallback onUndoDelete;

  @override
  ConsumerState<_BillTile> createState() => _BillTileState();
}

class _BillTileState extends ConsumerState<_BillTile> {
  bool _isMarkingPaid = false;

  String _daysRemainingLabel() {
    final due = DateTime(
      widget.bill.dueDate.year,
      widget.bill.dueDate.month,
      widget.bill.dueDate.day,
    );
    final diff = due.difference(widget.today).inDays;
    if (diff < 0) return '${-diff}d overdue';
    if (diff == 0) return 'Due today';
    return 'Due in ${diff}d';
  }

  Future<void> _markPaid() async {
    setState(() => _isMarkingPaid = true);
    try {
      final myId = ref.read(myMembershipProvider).valueOrNull?.id;
      await ref
          .read(billsRepositoryProvider)
          .markPaid(widget.bill.id, paidByMemberId: myId);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not mark as paid: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isMarkingPaid = false);
    }
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete bill?'),
        content: Text('"${widget.bill.title}" will be removed for everyone.'),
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
    widget.onSwipeDelete();
    widget.onConfirmedDelete();
  }

  @override
  Widget build(BuildContext context) {
    final bill = widget.bill;
    final currentUserId = ref.watch(currentUserProvider)?.id;
    final myRole = ref.watch(myMembershipProvider).valueOrNull?.role;
    final canDelete =
        bill.visibility == BillVisibility.family ||
        bill.userId == currentUserId ||
        myRole == MemberRole.admin;

    final card = PremiumListCard(
        padding: const EdgeInsets.all(16),
        child: InkWell(
        onTap: widget.onTap,
        onLongPress: canDelete ? () => _confirmDelete(context) : null,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (bill.visibility == BillVisibility.private) ...[
                        const Icon(
                          PhosphorIconsRegular.lockSimple,
                          size: 14,
                          color: kinlyMuted,
                        ),
                        const SizedBox(width: 6),
                      ],
                      Expanded(
                        child: Text(
                          bill.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      PremiumIconLabel(
                        icon: PhosphorIconsRegular.currencyInr,
                        label: bill.amount.toStringAsFixed(0),
                      ),
                      PremiumIconLabel(
                        icon: PhosphorIconsRegular.clock,
                        label: _daysRemainingLabel(),
                      ),
                      if (bill.recurrence != BillRecurrence.none)
                        PremiumIconLabel(
                          icon: PhosphorIconsRegular.repeat,
                          label: 'Repeats ${bill.recurrence.name}',
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: _isMarkingPaid ? null : _markPaid,
              child: Tooltip(
                message: 'Mark as paid',
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    color: kinlyGreen,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: _isMarkingPaid
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            PhosphorIconsBold.check,
                            color: Colors.white,
                            size: 20,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
        ),
    );

    if (!canDelete) return card;

    return UndoDismissible(
      dismissibleKey: ValueKey(bill.id),
      message: 'Bill deleted.',
      onDismissedImmediately: widget.onSwipeDelete,
      onConfirmedDismiss: widget.onConfirmedDelete,
      onUndo: widget.onUndoDelete,
      child: card,
    );
  }
}

class _PaymentHistorySheet extends ConsumerWidget {
  const _PaymentHistorySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(billPaymentHistoryProvider);
    final members = ref.watch(familyMembersProvider).valueOrNull ?? const <FamilyMember>[];
    final memberNames = {for (final m in members) m.id: m.displayName};

    return PremiumSheetScaffold(
      title: 'Payment history',
      child: historyAsync.when(
        data: (payments) {
          if (payments.isEmpty) {
            return const EmptyStatePanel(
              title: 'No payments yet',
              body: 'Bills you mark as paid will show up here.',
              icon: PhosphorIconsRegular.clockCounterClockwise,
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            itemCount: payments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final payment = payments[index];
              final paidByName = payment.paidBy == null
                  ? null
                  : memberNames[payment.paidBy];
              return PremiumListCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            payment.title,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              DateFormat.yMMMd().format(payment.paidAt),
                              if (paidByName != null) 'Paid by $paidByName',
                            ].join(' · '),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${payment.amount.toStringAsFixed(0)}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => const Center(
          child: EmptyStatePanel(
            title: 'Something went wrong',
            body: 'Please check your connection and try again.',
            icon: PhosphorIconsRegular.warning,
          ),
        ),
      ),
    );
  }
}
