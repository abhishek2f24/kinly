import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/member_avatar.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/relative_time.dart';
import '../../../core/theme.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../calendar/domain/calendar_event.dart';
import '../../calendar/presentation/event_form_dialog.dart';
import '../../family/domain/family_member.dart';
import '../../family/domain/member_color.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/event_checklist_item.dart';
import '../domain/event_comment.dart';
import 'event_comments_providers.dart';

Future<void> showEventDetailSheet(
  BuildContext context,
  WidgetRef ref, {
  required CalendarEvent event,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => EventDetailSheet(event: event),
  );
}

class EventDetailSheet extends ConsumerStatefulWidget {
  const EventDetailSheet({super.key, required this.event});

  final CalendarEvent event;

  @override
  ConsumerState<EventDetailSheet> createState() => _EventDetailSheetState();
}

class _EventDetailSheetState extends ConsumerState<EventDetailSheet> {
  final _commentController = TextEditingController();
  final _checklistController = TextEditingController();
  bool _isSending = false;
  bool _isAddingChecklistItem = false;

  @override
  void dispose() {
    _commentController.dispose();
    _checklistController.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    final body = _commentController.text.trim();
    if (body.isEmpty) return;
    final myMembership = ref.read(myMembershipProvider).valueOrNull;
    if (myMembership == null) return;

    setState(() => _isSending = true);
    try {
      final comment = EventComment(
        id: const Uuid().v4(),
        familyId: widget.event.familyId,
        eventId: widget.event.id,
        authorMemberId: myMembership.id,
        body: body,
        createdAt: DateTime.now(),
      );
      await ref.read(eventCommentsRepositoryProvider).addComment(comment);
      await ref
          .read(activityRepositoryProvider)
          .logActivity(
            familyId: widget.event.familyId,
            actorMemberId: myMembership.id,
            actionType: ActivityActionType.eventCommentAdded,
            summary:
                '${myMembership.displayName} commented on "${widget.event.title}"',
          );
      _commentController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not send comment: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _addChecklistItem() async {
    final title = _checklistController.text.trim();
    if (title.isEmpty) return;
    setState(() => _isAddingChecklistItem = true);
    try {
      final item = EventChecklistItem(
        id: const Uuid().v4(),
        familyId: widget.event.familyId,
        eventId: widget.event.id,
        title: title,
        isComplete: false,
        createdAt: DateTime.now(),
      );
      await ref.read(eventChecklistRepositoryProvider).addItem(item);
      _checklistController.clear();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not add checklist item: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isAddingChecklistItem = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members =
        ref.watch(familyMembersProvider).valueOrNull ?? <FamilyMember>[];
    final memberById = {for (final member in members) member.id: member};
    final commentsAsync = ref.watch(
      eventCommentsStreamProvider(widget.event.id),
    );
    final checklistAsync = ref.watch(
      eventChecklistStreamProvider(widget.event.id),
    );
    final participants = widget.event.memberIds
        .map((id) => memberById[id]?.displayName)
        .whereType<String>()
        .toList();
    final accent = widget.event.memberIds.isEmpty
        ? kinlyGreen
        : colorFromHex(
            memberById[widget.event.memberIds.first]?.color ?? '#C2694B',
          );

    return DraggableScrollableSheet(
      initialChildSize: 0.9,
      minChildSize: 0.54,
      maxChildSize: 0.96,
      expand: false,
      builder: (context, scrollController) {
        return FrostedPanel(
          borderRadius: 32,
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            children: [
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(top: 10),
                decoration: BoxDecoration(
                  color: kinlyInk.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: kinlyLine),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 12,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      widget.event.title,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.headlineSmall,
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: [
                                        _MetaPill(
                                          icon: PhosphorIconsRegular
                                              .calendarBlank,
                                          label: DateFormat.yMMMEd().format(
                                            widget.event.date,
                                          ),
                                        ),
                                        if (widget.event.time != null)
                                          _MetaPill(
                                            icon: PhosphorIconsRegular.clock,
                                            label: widget.event.time!,
                                          ),
                                        if (widget
                                                .event
                                                .reminderMinutesBefore !=
                                            null)
                                          _MetaPill(
                                            icon:
                                                PhosphorIconsRegular.bellSimple,
                                            label:
                                                '${widget.event.reminderMinutesBefore} min reminder',
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                onPressed: () => showEventFormDialog(
                                  context,
                                  ref,
                                  familyId: widget.event.familyId,
                                  initialDate: widget.event.date,
                                  existing: widget.event,
                                ),
                                icon: const Icon(
                                  PhosphorIconsRegular.pencilSimple,
                                ),
                              ),
                            ],
                          ),
                          if (participants.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: participants
                                  .map(
                                    (name) => Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: kinlyMist,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(name),
                                    ),
                                  )
                                  .toList(),
                            ),
                          ],
                          if (widget.event.notes != null &&
                              widget.event.notes!.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              widget.event.notes!,
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _SectionCard(
                      title: 'Checklist',
                      icon: PhosphorIconsRegular.checkSquareOffset,
                      child: checklistAsync.when(
                        data: (items) => _ChecklistSection(
                          items: items,
                          controller: _checklistController,
                          isAdding: _isAddingChecklistItem,
                          onAdd: _addChecklistItem,
                          onToggle: (item, value) => ref
                              .read(eventChecklistRepositoryProvider)
                              .setComplete(item.id, value),
                          onDelete: (item) => ref
                              .read(eventChecklistRepositoryProvider)
                              .deleteItem(item.id),
                        ),
                        loading: () => const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                        error: (e, _) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Could not load. Tap to retry.'),
                              TextButton(
                                onPressed: () => ref.invalidate(
                                  eventChecklistStreamProvider(widget.event.id),
                                ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _SectionCard(
                      title: 'Discussion',
                      icon: PhosphorIconsRegular.chatCircleDots,
                      child: commentsAsync.when(
                        data: (comments) {
                          if (comments.isEmpty) {
                            return const Padding(
                              padding: EdgeInsets.fromLTRB(16, 10, 16, 14),
                              child: Text(
                                'No comments yet. Start the thread here.',
                              ),
                            );
                          }
                          return Column(
                            children: comments.map((comment) {
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _CommentTile(
                                  comment: comment,
                                  author: memberById[comment.authorMemberId],
                                ),
                              );
                            }).toList(),
                          );
                        },
                        loading: () => const Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                        error: (e, _) => Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text('Could not load. Tap to retry.'),
                              TextButton(
                                onPressed: () => ref.invalidate(
                                  eventCommentsStreamProvider(widget.event.id),
                                ),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 90),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                  child: PremiumListCard(
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _commentController,
                            decoration: const InputDecoration(
                              hintText: 'Write a comment...',
                              prefixIcon: Icon(
                                PhosphorIconsRegular.chatCircleDots,
                              ),
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              fillColor: Colors.transparent,
                            ),
                            minLines: 1,
                            maxLines: 4,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendComment(),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _isSending
                            ? const SizedBox(
                                height: 24,
                                width: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : GestureDetector(
                                onTap: _sendComment,
                                child: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: kinlyInk,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: const Icon(
                                    PhosphorIconsBold.paperPlaneTilt,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: kinlyMist,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: kinlyGreenDeep),
          const SizedBox(width: 6),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: kinlyGreenDeep),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _ChecklistSection extends StatelessWidget {
  const _ChecklistSection({
    required this.items,
    required this.controller,
    required this.isAdding,
    required this.onAdd,
    required this.onToggle,
    required this.onDelete,
  });

  final List<EventChecklistItem> items;
  final TextEditingController controller;
  final bool isAdding;
  final VoidCallback onAdd;
  final void Function(EventChecklistItem item, bool value) onToggle;
  final void Function(EventChecklistItem item) onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (items.isEmpty)
          const Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'Add packing items, errands, calls, or things to remember.',
              ),
            ),
          )
        else
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => onToggle(item, !item.isComplete),
                    child: Container(
                      width: 24,
                      height: 24,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        color: item.isComplete ? kinlyGreen : Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: item.isComplete
                              ? kinlyGreen
                              : kinlyLine,
                        ),
                      ),
                      child: item.isComplete
                          ? const Icon(
                              PhosphorIconsBold.check,
                              size: 14,
                              color: Colors.white,
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.title,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        decoration: item.isComplete
                            ? TextDecoration.lineThrough
                            : null,
                        color: item.isComplete ? kinlyMuted : kinlyInk,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => onDelete(item),
                    icon: const Icon(PhosphorIconsRegular.x),
                  ),
                ],
              ),
            ),
          ),
        PremiumListCard(
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  decoration: const InputDecoration(
                    hintText: 'Add checklist item',
                    prefixIcon: Icon(PhosphorIconsRegular.plus),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    fillColor: Colors.transparent,
                  ),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => onAdd(),
                ),
              ),
              isAdding
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : IconButton(
                      onPressed: onAdd,
                      icon: const Icon(PhosphorIconsRegular.arrowRight),
                    ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CommentTile extends StatelessWidget {
  const _CommentTile({required this.comment, this.author});

  final EventComment comment;
  final FamilyMember? author;

  @override
  Widget build(BuildContext context) {
    final name = author?.displayName ?? 'Unknown';
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        author != null
            ? MemberAvatar(member: author!, radius: 18)
            : CircleAvatar(
                radius: 18,
                backgroundColor: kinlyMuted,
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      name,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    formatRelativeTime(comment.createdAt),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: kinlySoft,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Text(comment.body),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
