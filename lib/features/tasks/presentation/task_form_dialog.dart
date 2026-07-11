import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../../../core/premium_widgets.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/task_item.dart';
import 'tasks_providers.dart';

Future<void> showTaskFormDialog(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  TaskItem? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => TaskFormSheet(familyId: familyId, existing: existing),
  );
}

class TaskFormSheet extends ConsumerStatefulWidget {
  const TaskFormSheet({super.key, required this.familyId, this.existing});

  final String familyId;
  final TaskItem? existing;

  @override
  ConsumerState<TaskFormSheet> createState() => _TaskFormSheetState();
}

class _TaskFormSheetState extends ConsumerState<TaskFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _notesController;
  String? _assigneeId;
  DateTime? _dueDate;
  TaskPriority _priority = TaskPriority.medium;
  RecurringType _recurring = RecurringType.none;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _notesController = TextEditingController(text: existing?.notes ?? '');
    _assigneeId = existing?.assigneeId;
    _dueDate = existing?.dueDate;
    _priority = existing?.priority ?? TaskPriority.medium;
    _recurring = existing?.recurring ?? RecurringType.none;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final repo = ref.read(tasksRepositoryProvider);
    final myMembership = ref.read(myMembershipProvider).valueOrNull;
    final title = _titleController.text.trim();
    try {
      if (widget.existing == null) {
        final task = TaskItem(
          id: const Uuid().v4(),
          familyId: widget.familyId,
          title: title,
          assigneeId: _assigneeId,
          dueDate: _dueDate,
          priority: _priority,
          recurring: _recurring,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          isComplete: false,
          createdAt: DateTime.now(),
          createdBy: myMembership?.id,
        );
        await repo.createTask(task);
        if (myMembership != null) {
          await ref
              .read(activityRepositoryProvider)
              .logActivity(
                familyId: widget.familyId,
                actorMemberId: myMembership.id,
                actionType: ActivityActionType.taskCreated,
                summary: '${myMembership.displayName} added a task: "$title"',
              );
        }
      } else {
        await repo.updateTask(widget.existing!.id, {
          'title': title,
          'assignee_id': _assigneeId,
          'due_date': _dueDate?.toIso8601String(),
          'priority': _priority.name,
          'recurring': _recurring.name,
          'notes': _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
        });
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
    final members =
        ref.watch(familyMembersProvider).valueOrNull ?? <FamilyMember>[];

    return PremiumSheetScaffold(
      title: widget.existing == null ? 'New Task' : 'Edit Task',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Saving...' : 'Save Task',
        onPressed: _isSaving ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Task title'),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Title is required.'
                  : null,
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String?>(
              initialValue: _assigneeId,
              decoration: const InputDecoration(labelText: 'Assignee'),
              items: [
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Unassigned'),
                ),
                ...members.map(
                  (m) => DropdownMenuItem<String?>(
                    value: m.id,
                    child: Text(m.displayName),
                  ),
                ),
              ],
              onChanged: (value) => setState(() => _assigneeId = value),
            ),
            const SizedBox(height: 14),
            PremiumListCard(
              child: Column(
                children: [
                  _TaskRow(
                    label: 'Due date',
                    value: _dueDate == null
                        ? 'No due date'
                        : DateFormat.yMMMEd().format(_dueDate!),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _dueDate ?? DateTime.now(),
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365),
                        ),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365 * 2),
                        ),
                      );
                      if (picked != null) setState(() => _dueDate = picked);
                    },
                  ),
                  const Divider(height: 24),
                  DropdownButtonFormField<TaskPriority>(
                    initialValue: _priority,
                    decoration: const InputDecoration(labelText: 'Priority'),
                    items: TaskPriority.values
                        .map(
                          (p) =>
                              DropdownMenuItem(value: p, child: Text(p.name)),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _priority = value!),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<RecurringType>(
                    initialValue: _recurring,
                    decoration: const InputDecoration(labelText: 'Repeats'),
                    items: RecurringType.values
                        .map(
                          (r) =>
                              DropdownMenuItem(value: r, child: Text(r.name)),
                        )
                        .toList(),
                    onChanged: (value) => setState(() => _recurring = value!),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _notesController,
              maxLines: 3,
              decoration: const InputDecoration(hintText: 'Notes or details'),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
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

class _TaskRow extends StatelessWidget {
  const _TaskRow({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: [
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
            const Spacer(),
            Text(value, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
