import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/local_reminders.dart';
import '../../../core/premium_widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/bills_repository.dart';
import '../domain/bill.dart';
import 'bills_providers.dart';

/// 9 AM local time is used as the fixed reminder time for bill due dates.
DateTime _billReminderTime(DateTime dueDate) {
  return DateTime(dueDate.year, dueDate.month, dueDate.day, 9);
}

Future<void> _scheduleBillReminder(Bill bill) async {
  await LocalReminders.instance.scheduleReminder(
    id: LocalReminders.idFromUuid(bill.id),
    title: 'Bill due',
    body: '${bill.title} is due — ₹${bill.amount.toStringAsFixed(2)}',
    scheduledDate: _billReminderTime(bill.dueDate),
  );
}

Future<void> showBillFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  Bill? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BillFormSheet(familyId: familyId, existing: existing),
  );
}

class BillFormSheet extends ConsumerStatefulWidget {
  const BillFormSheet({super.key, required this.familyId, this.existing});

  final String familyId;
  final Bill? existing;

  @override
  ConsumerState<BillFormSheet> createState() => _BillFormSheetState();
}

class _BillFormSheetState extends ConsumerState<BillFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late DateTime _dueDate;
  late BillRecurrence _recurrence;
  late BillVisibility _visibility;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _amountController = TextEditingController(
      text: existing == null ? '' : existing.amount.toString(),
    );
    _dueDate = existing?.dueDate ?? DateTime.now();
    _recurrence = existing?.recurrence ?? BillRecurrence.none;
    _visibility = existing?.visibility ?? BillVisibility.family;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    try {
      final userId = ref.read(currentUserProvider)?.id;
      final repo = ref.read(billsRepositoryProvider);
      if (widget.existing == null) {
        final bill = Bill(
          id: newBillId(),
          familyId: widget.familyId,
          userId: _visibility == BillVisibility.private ? userId : null,
          title: _titleController.text.trim(),
          amount: double.parse(_amountController.text.trim()),
          dueDate: _dueDate,
          recurrence: _recurrence,
          visibility: _visibility,
          createdAt: DateTime.now(),
        );
        await repo.createBill(bill);
        await _scheduleBillReminder(bill);
      } else {
        await repo.updateBill(widget.existing!.id, {
          'user_id': _visibility == BillVisibility.private ? userId : null,
          'title': _titleController.text.trim(),
          'amount': double.parse(_amountController.text.trim()),
          'due_date':
              '${_dueDate.year.toString().padLeft(4, '0')}-'
              '${_dueDate.month.toString().padLeft(2, '0')}-'
              '${_dueDate.day.toString().padLeft(2, '0')}',
          'recurrence': _recurrence.name,
          'visibility': _visibility.name,
        });
        // Re-schedule under the same stable id so editing the due date
        // replaces (not duplicates) the previously scheduled reminder.
        await _scheduleBillReminder(
          Bill(
            id: widget.existing!.id,
            familyId: widget.existing!.familyId,
            userId: _visibility == BillVisibility.private ? userId : null,
            title: _titleController.text.trim(),
            amount: double.parse(_amountController.text.trim()),
            dueDate: _dueDate,
            recurrence: _recurrence,
            visibility: _visibility,
            createdAt: widget.existing!.createdAt,
          ),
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
      title: widget.existing == null ? 'New Bill' : 'Edit Bill',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Saving...' : 'Save Bill',
        onPressed: _isSaving ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Title'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Title is required.'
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
            InkWell(
              onTap: _pickDueDate,
              borderRadius: BorderRadius.circular(12),
              child: InputDecorator(
                decoration: const InputDecoration(labelText: 'Due date'),
                child: Text(
                  '${_dueDate.year}-${_dueDate.month.toString().padLeft(2, '0')}-${_dueDate.day.toString().padLeft(2, '0')}',
                ),
              ),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<BillRecurrence>(
              initialValue: _recurrence,
              decoration: const InputDecoration(labelText: 'Repeats'),
              items: const [
                DropdownMenuItem(
                  value: BillRecurrence.none,
                  child: Text('Does not repeat'),
                ),
                DropdownMenuItem(
                  value: BillRecurrence.monthly,
                  child: Text('Monthly'),
                ),
                DropdownMenuItem(
                  value: BillRecurrence.yearly,
                  child: Text('Yearly'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _recurrence = value);
              },
            ),
            const SizedBox(height: 14),
            SegmentedButton<BillVisibility>(
              segments: const [
                ButtonSegment(
                  value: BillVisibility.private,
                  label: Text('Private'),
                ),
                ButtonSegment(
                  value: BillVisibility.family,
                  label: Text('Family'),
                ),
              ],
              selected: {_visibility},
              onSelectionChanged: (selection) =>
                  setState(() => _visibility = selection.first),
            ),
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
