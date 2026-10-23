import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/analytics.dart';
import '../../../core/member_avatar.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../event_comments/presentation/event_detail_sheet.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/calendar_event.dart';
import 'calendar_providers.dart';

const _reminderOptions = <int?, String>{
  null: 'None',
  15: '15 min before',
  60: '1 hour before',
  1440: '1 day before',
};

Future<void> openEventEditor(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  required DateTime initialDate,
  CalendarEvent? existing,
}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => EventEditorScreen(
        familyId: familyId,
        initialDate: initialDate,
        existing: existing,
      ),
      fullscreenDialog: true,
    ),
  );
}

class EventEditorScreen extends ConsumerStatefulWidget {
  const EventEditorScreen({
    super.key,
    required this.familyId,
    required this.initialDate,
    this.existing,
  });

  final String familyId;
  final DateTime initialDate;
  final CalendarEvent? existing;

  @override
  ConsumerState<EventEditorScreen> createState() => _EventEditorScreenState();
}

class _EventEditorScreenState extends ConsumerState<EventEditorScreen> {
  final _titleController = TextEditingController();
  final _titleFocusNode = FocusNode();
  final _notesController = TextEditingController();
  late DateTime _date;
  TimeOfDay? _time;
  late Set<String> _selectedMemberIds;
  int? _reminderMinutesBefore;
  EventRecurrence _recurrence = EventRecurrence.none;
  bool _allDay = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController.text = existing?.title ?? '';
    _notesController.text = existing?.notes ?? '';
    _date = existing?.date ?? widget.initialDate;
    _selectedMemberIds = {...(existing?.memberIds ?? const <String>[])};
    _reminderMinutesBefore = existing?.reminderMinutesBefore;
    _recurrence = existing?.recurrence ?? EventRecurrence.none;
    _allDay = existing?.allDay ?? false;
    final existingTime = existing?.time;
    if (existingTime != null) {
      final parts = existingTime.split(':');
      _time = TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
    }
    _titleController.addListener(_refresh);
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _titleController.dispose();
    _titleFocusNode.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 2)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time ?? TimeOfDay.now(),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _promptAppendToNotes({
    required String title,
    required String hint,
    required String Function(String value) formatLine,
  }) async {
    final controller = TextEditingController();
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: InputDecoration(hintText: hint),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (value == null || value.isEmpty) return;
    final line = formatLine(value);
    final existingNotes = _notesController.text.trim();
    _notesController.text = existingNotes.isEmpty
        ? line
        : '$existingNotes\n$line';
  }

  Future<void> _editUrl() => _promptAppendToNotes(
    title: 'Add URL',
    hint: 'https://...',
    formatLine: (value) => 'URL: $value',
  );

  Future<void> _editLocation() => _promptAppendToNotes(
    title: 'Add location',
    hint: 'Where is this happening?',
    formatLine: (value) => 'Location: $value',
  );

  void _openChecklist() {
    if (widget.existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Save the event first, then open it to add a checklist.'),
        ),
      );
      return;
    }
    showEventDetailSheet(context, ref, event: widget.existing!);
  }

  Future<void> _save() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      _titleFocusNode.requestFocus();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a title for this event.')),
      );
      return;
    }
    setState(() => _isSaving = true);
    final repo = ref.read(calendarRepositoryProvider);
    final myMembership = ref.read(myMembershipProvider).valueOrNull;
    final timeString = (_allDay || _time == null)
        ? null
        : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}';
    try {
      if (widget.existing == null) {
        final event = CalendarEvent(
          id: const Uuid().v4(),
          familyId: widget.familyId,
          title: title,
          date: _date,
          time: timeString,
          notes: _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          memberIds: _selectedMemberIds.toList(),
          reminderMinutesBefore: _reminderMinutesBefore,
          createdBy: myMembership?.id,
          recurrence: _recurrence,
          allDay: _allDay,
          createdAt: DateTime.now(),
        );
        await repo.createEvent(event);
        await Analytics.logEvent(
          'event_created',
          parameters: {'recurring': _recurrence != EventRecurrence.none},
        );
        if (myMembership != null) {
          await ref
              .read(activityRepositoryProvider)
              .logActivity(
                familyId: widget.familyId,
                actorMemberId: myMembership.id,
                actionType: ActivityActionType.eventCreated,
                summary:
                    '${myMembership.displayName} created "$title" on ${DateFormat.MMMd().add_E().format(_date)}',
              );
        }
      } else {
        await repo.updateEvent(widget.existing!.id, {
          'title': title,
          'date': DateTime(
            _date.year,
            _date.month,
            _date.day,
          ).toIso8601String(),
          'time': timeString,
          'notes': _notesController.text.trim().isEmpty
              ? null
              : _notesController.text.trim(),
          'member_ids': _selectedMemberIds.toList(),
          'reminder_minutes_before': _reminderMinutesBefore,
          'recurrence': _recurrence.name,
          'all_day': _allDay,
        });
        if (myMembership != null) {
          await ref
              .read(activityRepositoryProvider)
              .logActivity(
                familyId: widget.familyId,
                actorMemberId: myMembership.id,
                actionType: ActivityActionType.eventUpdated,
                summary: '${myMembership.displayName} updated "$title"',
              );
        }
      }
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final members =
        ref.watch(familyMembersProvider).valueOrNull ?? <FamilyMember>[];

    return PremiumScaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(PhosphorIconsRegular.arrowLeft),
        ),
        title: Text(widget.existing == null ? 'New Event' : 'Edit Event'),
        actions: [
          TextButton(
            onPressed: _isSaving ? null : _save,
            child: Text(_isSaving ? 'Saving...' : 'Save'),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                children: [
                  TextField(
                    controller: _titleController,
                    focusNode: _titleFocusNode,
                    style: Theme.of(
                      context,
                    ).textTheme.displayMedium?.copyWith(fontSize: 34),
                    decoration: const InputDecoration(
                      hintText: 'Title *',
                      fillColor: Colors.transparent,
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 0,
                        vertical: 10,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                  PremiumListCard(
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        _EventSettingRow(
                          icon: PhosphorIconsRegular.calendar,
                          label: DateFormat.yMMMEd().format(_date),
                          trailing: const Icon(PhosphorIconsRegular.caretRight),
                          onTap: _pickDate,
                        ),
                        const Divider(height: 1),
                        _EventSettingRow(
                          icon: PhosphorIconsRegular.sun,
                          label: 'All-day',
                          trailing: Switch(
                            value: _allDay,
                            activeTrackColor: kinlyGreen,
                            onChanged: (value) =>
                                setState(() => _allDay = value),
                          ),
                          onTap: () => setState(() => _allDay = !_allDay),
                        ),
                        if (!_allDay) ...[
                          const Divider(height: 1),
                          _EventSettingRow(
                            icon: PhosphorIconsRegular.clock,
                            label: _time == null
                                ? 'Add time'
                                : _time!.format(context),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_time != null)
                                  IconButton(
                                    onPressed: () =>
                                        setState(() => _time = null),
                                    icon: const Icon(PhosphorIconsRegular.x),
                                  ),
                                const Icon(PhosphorIconsRegular.caretRight),
                              ],
                            ),
                            onTap: _pickTime,
                          ),
                        ],
                        const Divider(height: 1),
                        _EventSettingRow(
                          icon: PhosphorIconsRegular.repeat,
                          label: 'Repeats',
                          trailing: DropdownButtonHideUnderline(
                            child: DropdownButton<EventRecurrence>(
                              value: _recurrence,
                              borderRadius: BorderRadius.circular(20),
                              items: EventRecurrence.values
                                  .map(
                                    (r) => DropdownMenuItem(
                                      value: r,
                                      child: Text(
                                        r == EventRecurrence.none
                                            ? 'Never'
                                            : r.name,
                                      ),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) =>
                                  setState(() => _recurrence = value!),
                            ),
                          ),
                          onTap: () {},
                        ),
                        const Divider(height: 1),
                        _EventSettingRow(
                          icon: PhosphorIconsRegular.bellSimple,
                          label: _reminderOptions[_reminderMinutesBefore]!,
                          trailing: DropdownButtonHideUnderline(
                            child: DropdownButton<int?>(
                              value: _reminderMinutesBefore,
                              borderRadius: BorderRadius.circular(20),
                              items: _reminderOptions.entries
                                  .map(
                                    (e) => DropdownMenuItem<int?>(
                                      value: e.key,
                                      child: Text(e.value),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (value) => setState(
                                () => _reminderMinutesBefore = value,
                              ),
                            ),
                          ),
                          onTap: () {},
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  PremiumListCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Participants',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: members.map((member) {
                            final selected = _selectedMemberIds.contains(
                              member.id,
                            );
                            return FilterChip(
                              selected: selected,
                              onSelected: (value) => setState(() {
                                if (value) {
                                  _selectedMemberIds.add(member.id);
                                } else {
                                  _selectedMemberIds.remove(member.id);
                                }
                              }),
                              avatar: MemberAvatar(member: member, radius: 10),
                              label: Text(member.displayName),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  PremiumListCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notes',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _notesController,
                          maxLines: 5,
                          decoration: const InputDecoration(
                            hintText:
                                'Add context, links, prep details, or day-of notes.',
                          ),
                        ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _EditorChip(
                              icon: PhosphorIconsRegular.link,
                              label: 'URL',
                              onTap: _editUrl,
                            ),
                            _EditorChip(
                              icon: PhosphorIconsRegular.mapPin,
                              label: 'Location',
                              onTap: _editLocation,
                            ),
                            _EditorChip(
                              icon: PhosphorIconsRegular.checkSquareOffset,
                              label: 'Checklist',
                              onTap: _openChecklist,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
              child: PremiumActionButton(
                label: _isSaving ? 'Saving...' : 'Save Event',
                onPressed: _isSaving ? null : _save,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventSettingRow extends StatelessWidget {
  const _EventSettingRow({
    required this.icon,
    required this.label,
    required this.trailing,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        child: Row(
          children: [
            Icon(icon, color: kinlyGreenDeep, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
            ),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _EditorChip extends StatelessWidget {
  const _EditorChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: kinlyMist,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: kinlyGreenDeep),
            const SizedBox(width: 8),
            Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}
