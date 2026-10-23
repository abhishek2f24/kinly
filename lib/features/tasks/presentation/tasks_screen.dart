import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/undo_dismissible.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/task_item.dart';
import 'task_form_dialog.dart';
import 'tasks_providers.dart';

enum _TaskFilter { current, upcoming, completed, mine }

class TasksScreen extends ConsumerStatefulWidget {
  const TasksScreen({super.key});

  @override
  ConsumerState<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends ConsumerState<TasksScreen> {
  final Set<String> _pendingDeleteIds = {};
  _TaskFilter _filter = _TaskFilter.current;

  @override
  Widget build(BuildContext context) {
    final tasksAsync = ref.watch(tasksStreamProvider);
    final membership = ref.watch(myMembershipProvider).valueOrNull;
    final members = ref.watch(familyMembersProvider).valueOrNull ?? [];
    final memberNames = {for (final m in members) m.id: m.displayName};
    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Tasks')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showTaskFormDialog(
          context,
          ref,
          familyId: membership?.familyId ?? '',
        ),
        icon: const Icon(PhosphorIconsBold.plus),
        label: const Text('New Task'),
      ),
      child: tasksAsync.when(
        data: (allTasks) {
          final visible = _applyFilter(
            allTasks.where((t) => !_pendingDeleteIds.contains(t.id)).toList(),
            membership?.id,
            today,
          );

          final groups = <String, List<TaskItem>>{};
          for (final task in visible) {
            final key = task.isComplete
                ? 'Completed'
                : task.dueDate == null
                ? 'No due date'
                : DateFormat.yMMMEd().format(task.dueDate!);
            groups.putIfAbsent(key, () => []).add(task);
          }

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 118),
              children: [
                PremiumPageTitle(
                  title: 'Tasks that keep the home moving',
                  subtitle: _filterLabel(_filter),
                ),
                const SizedBox(height: 16),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        label: 'Current',
                        selected: _filter == _TaskFilter.current,
                        onTap: () =>
                            setState(() => _filter = _TaskFilter.current),
                      ),
                      _FilterChip(
                        label: 'Upcoming',
                        selected: _filter == _TaskFilter.upcoming,
                        onTap: () =>
                            setState(() => _filter = _TaskFilter.upcoming),
                      ),
                      _FilterChip(
                        label: 'Completed',
                        selected: _filter == _TaskFilter.completed,
                        onTap: () =>
                            setState(() => _filter = _TaskFilter.completed),
                      ),
                      _FilterChip(
                        label: 'Assigned to me',
                        selected: _filter == _TaskFilter.mine,
                        onTap: () => setState(() => _filter = _TaskFilter.mine),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                if (visible.isEmpty)
                  EmptyStatePanel(
                    title: 'Nothing pressing',
                    body:
                        'Start with one small thing and it will show up here.',
                    icon: PhosphorIconsRegular.checkSquareOffset,
                    action: PremiumActionButton(
                      label: 'Add Task',
                      onPressed: () => showTaskFormDialog(
                        context,
                        ref,
                        familyId: membership?.familyId ?? '',
                      ),
                    ),
                  )
                else
                  ...groups.entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              entry.key,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: kinlyGreenDeep),
                            ),
                          ),
                          ...entry.value.map(
                            (task) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _TaskTile(
                                task: task,
                                assigneeName: task.assigneeId == null
                                    ? null
                                    : memberNames[task.assigneeId],
                                onSwipeDelete: () {
                                  setState(
                                    () => _pendingDeleteIds.add(task.id),
                                  );
                                },
                                onConfirmedDelete: () {
                                  ref
                                      .read(tasksRepositoryProvider)
                                      .deleteTask(task.id);
                                },
                                onUndoDelete: () {
                                  if (mounted) {
                                    setState(
                                      () => _pendingDeleteIds.remove(task.id),
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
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
              onPressed: () => ref.invalidate(tasksStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }

  List<TaskItem> _applyFilter(
    List<TaskItem> tasks,
    String? memberId,
    DateTime today,
  ) {
    final filtered = switch (_filter) {
      _TaskFilter.current => tasks.where((task) {
        if (task.isComplete) return false;
        if (task.dueDate == null) return true;
        final due = DateTime(
          task.dueDate!.year,
          task.dueDate!.month,
          task.dueDate!.day,
        );
        return !due.isAfter(today);
      }),
      _TaskFilter.upcoming => tasks.where((task) {
        if (task.isComplete || task.dueDate == null) return false;
        final due = DateTime(
          task.dueDate!.year,
          task.dueDate!.month,
          task.dueDate!.day,
        );
        return due.isAfter(today);
      }),
      _TaskFilter.completed => tasks.where((task) => task.isComplete),
      _TaskFilter.mine => tasks.where(
        (task) =>
            !task.isComplete && memberId != null && task.assigneeId == memberId,
      ),
    }.toList();

    filtered.sort((a, b) {
      if (a.isComplete != b.isComplete) return a.isComplete ? 1 : -1;
      if (a.dueDate == null && b.dueDate == null) return 0;
      if (a.dueDate == null) return 1;
      if (b.dueDate == null) return -1;
      return a.dueDate!.compareTo(b.dueDate!);
    });
    return filtered;
  }

  String _filterLabel(_TaskFilter filter) {
    return switch (filter) {
      _TaskFilter.current => 'The important things due now',
      _TaskFilter.upcoming => 'Everything on the horizon',
      _TaskFilter.completed => 'Finished chores and checked-off items',
      _TaskFilter.mine => 'Tasks currently assigned to you',
    };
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
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        selected: selected,
        onSelected: (_) => onTap(),
        label: Text(label),
      ),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  const _TaskTile({
    required this.task,
    this.assigneeName,
    required this.onSwipeDelete,
    required this.onConfirmedDelete,
    required this.onUndoDelete,
  });

  final TaskItem task;
  final String? assigneeName;
  final VoidCallback onSwipeDelete;
  final VoidCallback onConfirmedDelete;
  final VoidCallback onUndoDelete;

  Color _priorityColor() {
    return switch (task.priority) {
      TaskPriority.high => const Color(0xFFE26666),
      TaskPriority.medium => const Color(0xFFFFA744),
      TaskPriority.low => kinlyGreen,
    };
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete task?'),
        content: Text('"${task.title}" will be removed for everyone.'),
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
        task.createdBy == null ||
        task.createdBy == myMembership?.id ||
        myMembership?.role == MemberRole.admin;

    final card = PremiumListCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => showTaskFormDialog(
            context,
            ref,
            familyId: task.familyId,
            existing: task,
          ),
          onLongPress: canDelete ? () => _confirmDelete(context) : null,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () async {
                    final isComplete = !task.isComplete;
                    await ref
                        .read(tasksRepositoryProvider)
                        .setComplete(task.id, isComplete);
                    if (!isComplete) return;
                    final myMembership = ref
                        .read(myMembershipProvider)
                        .valueOrNull;
                    if (myMembership == null) return;
                    await ref
                        .read(activityRepositoryProvider)
                        .logActivity(
                          familyId: task.familyId,
                          actorMemberId: myMembership.id,
                          actionType: ActivityActionType.taskCompleted,
                          summary:
                              '${myMembership.displayName} completed "${task.title}"',
                        );
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: task.isComplete ? kinlyGreen : Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: task.isComplete ? kinlyGreen : kinlyLine,
                        width: 1.4,
                      ),
                    ),
                    child: task.isComplete
                        ? const Icon(
                            PhosphorIconsBold.check,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              decoration: task.isComplete
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          if (assigneeName != null)
                            PremiumIconLabel(
                              icon: PhosphorIconsRegular.user,
                              label: assigneeName!,
                            ),
                          if (task.recurring.name != 'none')
                            PremiumIconLabel(
                              icon: PhosphorIconsRegular.repeat,
                              label: 'Repeats ${task.recurring.name}',
                            ),
                          if (task.notes != null && task.notes!.isNotEmpty)
                            PremiumIconLabel(
                              icon: PhosphorIconsRegular.notePencil,
                              label: task.notes!,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  width: 10,
                  height: 42,
                  decoration: BoxDecoration(
                    color: _priorityColor(),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ],
            ),
          ),
        ),
    );

    if (!canDelete) return card;

    return UndoDismissible(
      dismissibleKey: ValueKey(task.id),
      message: 'Task deleted.',
      onDismissedImmediately: onSwipeDelete,
      onConfirmedDismiss: onConfirmedDelete,
      onUndo: onUndoDelete,
      child: card,
    );
  }
}
