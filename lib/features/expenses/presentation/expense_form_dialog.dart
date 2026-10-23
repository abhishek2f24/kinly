import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/premium_widgets.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/expense.dart';
import 'expenses_providers.dart';

Future<void> showExpenseFormDialog(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  required List<FamilyMember> members,
  Expense? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => ExpenseFormSheet(
      familyId: familyId,
      members: members,
      existing: existing,
    ),
  );
}

class ExpenseFormSheet extends ConsumerStatefulWidget {
  const ExpenseFormSheet({
    super.key,
    required this.familyId,
    required this.members,
    this.existing,
  });

  final String familyId;
  final List<FamilyMember> members;
  final Expense? existing;

  @override
  ConsumerState<ExpenseFormSheet> createState() => _ExpenseFormSheetState();
}

class _ExpenseFormSheetState extends ConsumerState<ExpenseFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _amountController = TextEditingController();
  String? _paidBy;
  SplitType _splitType = SplitType.equal;
  final Map<String, TextEditingController> _customControllers = {};
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    if (existing != null) {
      _descriptionController.text = existing.description;
      _amountController.text = existing.amount.toString();
      _paidBy = existing.paidBy;
      _splitType = existing.splitType;
    } else {
      final myId = ref.read(myMembershipProvider).valueOrNull?.id;
      _paidBy = (myId != null && widget.members.any((m) => m.id == myId))
          ? myId
          : (widget.members.isNotEmpty ? widget.members.first.id : null);
    }
    for (final member in widget.members) {
      final share = existing?.shares[member.id];
      _customControllers[member.id] = TextEditingController(
        text: share == null ? '' : share.toString(),
      );
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _amountController.dispose();
    for (final controller in _customControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_paidBy == null || widget.members.isEmpty) return;
    final amount = double.parse(_amountController.text.trim());

    Map<String, double> shares;
    if (_splitType == SplitType.equal) {
      final perMember = amount / widget.members.length;
      shares = {for (final member in widget.members) member.id: perMember};
    } else {
      shares = {
        for (final member in widget.members)
          member.id:
              double.tryParse(_customControllers[member.id]!.text.trim()) ?? 0,
      };
      final total = shares.values.fold<double>(0, (a, b) => a + b);
      if ((total - amount).abs() > 0.01) {
        setState(
          () => _errorMessage =
              'Custom shares must add up to ₹${amount.toStringAsFixed(2)}.',
        );
        return;
      }
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final description = _descriptionController.text.trim();
      final myMembership = ref.read(myMembershipProvider).valueOrNull;
      if (widget.existing == null) {
        final expense = Expense(
          id: const Uuid().v4(),
          familyId: widget.familyId,
          description: description,
          amount: amount,
          paidBy: _paidBy!,
          splitType: _splitType,
          shares: shares,
          createdAt: DateTime.now(),
          createdBy: myMembership?.id,
        );
        await ref.read(expensesRepositoryProvider).createExpense(expense);
        if (myMembership != null) {
          await ref
              .read(activityRepositoryProvider)
              .logActivity(
                familyId: widget.familyId,
                actorMemberId: myMembership.id,
                actionType: ActivityActionType.expenseAdded,
                summary:
                    '${myMembership.displayName} logged an expense: $description ₹${amount.toStringAsFixed(0)}',
              );
        }
      } else {
        await ref.read(expensesRepositoryProvider).updateExpense(
          widget.existing!.id,
          {
            'description': description,
            'amount': amount,
            'paid_by': _paidBy,
            'split_type': _splitType.name,
            'shares': shares,
          },
        );
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => _errorMessage = 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PremiumSheetScaffold(
      title: widget.existing == null ? 'Add Expense' : 'Edit Expense',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Saving...' : 'Save Expense',
        onPressed: _isSaving ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          children: [
            TextFormField(
              controller: _descriptionController,
              decoration: const InputDecoration(hintText: 'Description'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Description is required.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(hintText: 'Amount'),
              validator: (value) {
                final parsed = value == null ? null : double.tryParse(value);
                if (parsed == null) return 'Enter a valid amount.';
                if (parsed <= 0) return 'Amount must be greater than 0.';
                return null;
              },
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _paidBy,
              decoration: const InputDecoration(labelText: 'Paid by'),
              items: widget.members
                  .map(
                    (member) => DropdownMenuItem(
                      value: member.id,
                      child: Text(member.displayName),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _paidBy = value),
            ),
            const SizedBox(height: 14),
            SegmentedButton<SplitType>(
              segments: const [
                ButtonSegment(value: SplitType.equal, label: Text('Equal')),
                ButtonSegment(value: SplitType.custom, label: Text('Custom')),
              ],
              selected: {_splitType},
              onSelectionChanged: (selection) =>
                  setState(() => _splitType = selection.first),
            ),
            if (_splitType == SplitType.custom) ...[
              const SizedBox(height: 14),
              ...widget.members.map(
                (member) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextFormField(
                    controller: _customControllers[member.id],
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      hintText: '${member.displayName} share',
                    ),
                  ),
                ),
              ),
            ],
            if (_errorMessage != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorMessage!,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: const Color(0xFFC95F5F),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
