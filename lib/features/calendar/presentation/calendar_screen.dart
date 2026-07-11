import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../../core/member_avatar.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/undo_dismissible.dart';
import '../../family/domain/family_member.dart';
import '../../family/domain/member_color.dart';
import '../../family/presentation/family_providers.dart';
import '../../event_comments/presentation/event_detail_sheet.dart';
import '../domain/calendar_event.dart';
import 'calendar_providers.dart';
import 'day_detail_screen.dart';
import 'event_form_dialog.dart';

enum _CalendarView { month, today, week, day }

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = _dateOnly(DateTime.now());
  DateTime _selectedDay = _dateOnly(DateTime.now());
  _CalendarView _view = _CalendarView.month;
  final Set<String> _filterMemberIds = {};
  final Set<String> _pendingDeleteIds = {};

  List<CalendarEvent> _applyMemberFilter(List<CalendarEvent> events) {
    var filtered = events.where((e) => !_pendingDeleteIds.contains(e.id));
    if (_filterMemberIds.isNotEmpty) {
      filtered = filtered.where(
        (e) => e.memberIds.any(_filterMemberIds.contains),
      );
    }
    return filtered.toList();
  }

  @override
  Widget build(BuildContext context) {
    final eventsAsync = ref.watch(calendarEventsStreamProvider);
    final members =
        ref.watch(familyMembersProvider).valueOrNull ?? <FamilyMember>[];
    final memberById = {for (final m in members) m.id: m};
    final familyId = ref.watch(myMembershipProvider).valueOrNull?.familyId;

    return PremiumScaffold(
      appBar: AppBar(
        title: const Text('Family Hub'),
        actions: [
          IconButton(
            onPressed: () => context.push('/search'),
            icon: const Icon(PhosphorIconsRegular.magnifyingGlass),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () => context.push('/settings'),
              child: Center(child: _MemberStackChip(members: members)),
            ),
          ),
        ],
      ),
      child: eventsAsync.when(
        data: (allEvents) {
          final events = _applyMemberFilter(allEvents);
          List<CalendarEvent> eventsForDay(DateTime day) =>
              events.where((e) => eventOccursOn(e, day)).toList();

          final today = _dateOnly(DateTime.now());
          final todayEvents = eventsForDay(today);
          // Expand recurring events across the next 7 days into individual
          // occurrence rows (each stamped with its actual occurrence date),
          // rather than only matching the event's original anchor date.
          final weekEvents = <CalendarEvent>[];
          for (var i = 0; i < 7; i++) {
            final day = today.add(Duration(days: i));
            for (final event in events.where((e) => eventOccursOn(e, day))) {
              weekEvents.add(
                event.recurrence == EventRecurrence.none
                    ? event
                    : CalendarEvent(
                        id: event.id,
                        familyId: event.familyId,
                        title: event.title,
                        date: day,
                        time: event.time,
                        notes: event.notes,
                        memberIds: event.memberIds,
                        reminderMinutesBefore: event.reminderMinutesBefore,
                        createdBy: event.createdBy,
                        recurrence: event.recurrence,
                        allDay: event.allDay,
                        createdAt: event.createdAt,
                      ),
              );
            }
          }
          weekEvents.sort((a, b) => a.date.compareTo(b.date));

          return SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: _CalendarTopBar(
                    focusedDay: _focusedDay,
                    currentView: _view,
                    onViewChanged: (view) => setState(() => _view = view),
                  ),
                ),
                if (members.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                    child: _MemberFilterRail(
                      members: members,
                      selectedIds: _filterMemberIds,
                      onToggle: (id) => setState(() {
                        if (_filterMemberIds.contains(id)) {
                          _filterMemberIds.remove(id);
                        } else {
                          _filterMemberIds.add(id);
                        }
                      }),
                    ),
                  ),
                const SizedBox(height: 12),
                Expanded(
                  child: switch (_view) {
                    _CalendarView.month => _MonthView(
                      focusedDay: _focusedDay,
                      selectedDay: _selectedDay,
                      eventsForDay: eventsForDay,
                      memberById: memberById,
                      onDaySelected: (selected, focused) {
                        setState(() {
                          _selectedDay = _dateOnly(selected);
                          _focusedDay = _dateOnly(focused);
                        });
                        if (familyId != null) {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => DayDetailScreen(
                                date: _dateOnly(selected),
                                familyId: familyId,
                              ),
                            ),
                          );
                        }
                      },
                      onPageChanged: (focused) =>
                          setState(() => _focusedDay = _dateOnly(focused)),
                      selectedDayEvents: eventsForDay(_selectedDay),
                      pendingDeleteIds: _pendingDeleteIds,
                      onSwipeDelete: (id) =>
                          setState(() => _pendingDeleteIds.add(id)),
                      onUndoDelete: (id) {
                        if (mounted) {
                          setState(() => _pendingDeleteIds.remove(id));
                        }
                      },
                    ),
                    _CalendarView.today => _AgendaView(
                      title: 'Today',
                      subtitle: DateFormat.yMMMEd().format(today),
                      events: todayEvents,
                      memberById: memberById,
                      pendingDeleteIds: _pendingDeleteIds,
                      onSwipeDelete: (id) =>
                          setState(() => _pendingDeleteIds.add(id)),
                      onUndoDelete: (id) {
                        if (mounted) {
                          setState(() => _pendingDeleteIds.remove(id));
                        }
                      },
                    ),
                    _CalendarView.week => _AgendaView(
                      title: 'This week',
                      subtitle: 'The next 7 days at a glance',
                      events: weekEvents,
                      memberById: memberById,
                      pendingDeleteIds: _pendingDeleteIds,
                      onSwipeDelete: (id) =>
                          setState(() => _pendingDeleteIds.add(id)),
                      onUndoDelete: (id) {
                        if (mounted) {
                          setState(() => _pendingDeleteIds.remove(id));
                        }
                      },
                      showDate: true,
                    ),
                    _CalendarView.day => _DayTimelineView(
                      selectedDay: _selectedDay,
                      dayEvents: eventsForDay(_selectedDay),
                      memberById: memberById,
                      familyId: familyId,
                      pendingDeleteIds: _pendingDeleteIds,
                      onSwipeDelete: (id) =>
                          setState(() => _pendingDeleteIds.add(id)),
                      onUndoDelete: (id) {
                        if (mounted) {
                          setState(() => _pendingDeleteIds.remove(id));
                        }
                      },
                    ),
                  },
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
              onPressed: () => ref.invalidate(calendarEventsStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberStackChip extends StatelessWidget {
  const _MemberStackChip({required this.members});

  final List<FamilyMember> members;

  @override
  Widget build(BuildContext context) {
    final shown = members.take(3).length;
    if (shown == 0) {
      return const Icon(PhosphorIconsRegular.usersThree, color: kinlyMuted);
    }
    return SizedBox(
      width: shown * 16.0 + 20,
      height: 32,
      child: Stack(
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * 16.0,
              child: MemberAvatar(member: members[i], radius: 15),
            ),
        ],
      ),
    );
  }
}

class _CalendarTopBar extends StatelessWidget {
  const _CalendarTopBar({
    required this.focusedDay,
    required this.currentView,
    required this.onViewChanged,
  });

  final DateTime focusedDay;
  final _CalendarView currentView;
  final void Function(_CalendarView view) onViewChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: kinlyMist,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                PhosphorIconsDuotone.calendarCheck,
                color: kinlyGreenDeep,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    DateFormat.yMMMM().format(focusedDay),
                    style: Theme.of(context).textTheme.headlineSmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Shared family schedule',
                    style: Theme.of(context).textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _ViewChip(
                  label: 'Month',
                  selected: currentView == _CalendarView.month,
                  onTap: () => onViewChanged(_CalendarView.month),
                ),
                const SizedBox(width: 6),
                _ViewChip(
                  label: 'Week',
                  selected: currentView == _CalendarView.week,
                  onTap: () => onViewChanged(_CalendarView.week),
                ),
                const SizedBox(width: 6),
                _ViewChip(
                  label: 'Day',
                  selected: currentView == _CalendarView.day,
                  onTap: () => onViewChanged(_CalendarView.day),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ViewChip extends StatelessWidget {
  const _ViewChip({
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
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? kinlyInk : kinlyMist,
          borderRadius: BorderRadius.circular(18),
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

class _MemberFilterRail extends StatelessWidget {
  const _MemberFilterRail({
    required this.members,
    required this.selectedIds,
    required this.onToggle,
  });

  final List<FamilyMember> members;
  final Set<String> selectedIds;
  final void Function(String memberId) onToggle;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 50,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final member = members[index];
          final selected = selectedIds.contains(member.id);
          return GestureDetector(
            onTap: () => onToggle(member.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? kinlyMist : Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: selected ? colorFromHex(member.color) : kinlyLine,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  MemberAvatar(member: member, radius: 9),
                  const SizedBox(width: 8),
                  Text(
                    member.displayName,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          );
        },
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemCount: members.length,
      ),
    );
  }
}

class _MonthView extends ConsumerWidget {
  const _MonthView({
    required this.focusedDay,
    required this.selectedDay,
    required this.eventsForDay,
    required this.memberById,
    required this.onDaySelected,
    required this.onPageChanged,
    required this.selectedDayEvents,
    required this.pendingDeleteIds,
    required this.onSwipeDelete,
    required this.onUndoDelete,
  });

  final DateTime focusedDay;
  final DateTime selectedDay;
  final List<CalendarEvent> Function(DateTime) eventsForDay;
  final Map<String, FamilyMember> memberById;
  final void Function(DateTime selected, DateTime focused) onDaySelected;
  final void Function(DateTime focused) onPageChanged;
  final List<CalendarEvent> selectedDayEvents;
  final Set<String> pendingDeleteIds;
  final void Function(String id) onSwipeDelete;
  final void Function(String id) onUndoDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TableCalendar<CalendarEvent>(
              firstDay: DateTime.utc(2020, 1, 1),
              lastDay: DateTime.utc(2035, 12, 31),
              focusedDay: focusedDay,
              selectedDayPredicate: (day) => isSameDay(selectedDay, day),
              eventLoader: eventsForDay,
              sixWeekMonthsEnforced: true,
              calendarFormat: CalendarFormat.month,
              headerVisible: false,
              rowHeight: 64,
              // TableCalendar installs a vertical swipe gesture by default
              // (for switching month/2-week/week format) that competes with
              // the outer SingleChildScrollView for vertical drags starting
              // on the grid. Restricting to horizontal-only (month paging)
              // lets vertical drags fall through to the page's scroll view.
              availableGestures: AvailableGestures.horizontalSwipe,
              daysOfWeekStyle: const DaysOfWeekStyle(
                weekdayStyle: TextStyle(
                  color: kinlyMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
                weekendStyle: TextStyle(
                  color: kinlyMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              calendarStyle: CalendarStyle(
                outsideTextStyle: const TextStyle(color: Color(0xFFBDC4C1)),
                weekendTextStyle: const TextStyle(color: kinlyInk),
                defaultTextStyle: const TextStyle(
                  color: kinlyInk,
                  fontSize: 18,
                  fontWeight: FontWeight.w500,
                ),
                selectedDecoration: const BoxDecoration(
                  color: kinlyGreen,
                  shape: BoxShape.circle,
                ),
                selectedTextStyle: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
                todayDecoration: BoxDecoration(
                  color: kinlyGreen.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                todayTextStyle: const TextStyle(
                  color: kinlyGreenDeep,
                  fontWeight: FontWeight.w800,
                ),
                markerDecoration: const BoxDecoration(),
              ),
              onDaySelected: onDaySelected,
              onPageChanged: onPageChanged,
              calendarBuilders: CalendarBuilders<CalendarEvent>(
                markerBuilder: (context, day, dayEvents) {
                  if (dayEvents.isEmpty) return null;
                  return Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Column(
                      children: dayEvents.take(2).map((event) {
                        final colors = _memberColorsForEvent(event, memberById);
                        return Container(
                          height: 5,
                          margin: const EdgeInsets.only(bottom: 3),
                          decoration: BoxDecoration(
                            color: colors.isEmpty
                                ? kinlyGreen
                                : colors.first,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 112),
            child: FrostedPanel(
              borderRadius: 26,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumSectionTitle(
                    title: DateFormat('EEE, d MMM').format(selectedDay),
                    subtitle: selectedDayEvents.isEmpty
                        ? 'Nothing planned here yet.'
                        : '${selectedDayEvents.length} plans on this day',
                  ),
                  const SizedBox(height: 12),
                  if (selectedDayEvents.isEmpty)
                    const Text(
                      'Open day. Add a family plan, reminder, pickup, or errand.',
                    )
                  else
                    ...selectedDayEvents
                        .take(3)
                        .map(
                          (event) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _EventRow(
                              event: event,
                              memberById: memberById,
                              pendingDeleteIds: pendingDeleteIds,
                              onSwipeDelete: onSwipeDelete,
                              onUndoDelete: onUndoDelete,
                              showDate: false,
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
  }
}

class _DayTimelineView extends ConsumerWidget {
  const _DayTimelineView({
    required this.selectedDay,
    required this.dayEvents,
    required this.memberById,
    required this.familyId,
    required this.pendingDeleteIds,
    required this.onSwipeDelete,
    required this.onUndoDelete,
  });

  static const double _hourHeight = 64;

  final DateTime selectedDay;
  final List<CalendarEvent> dayEvents;
  final Map<String, FamilyMember> memberById;
  final String? familyId;
  final Set<String> pendingDeleteIds;
  final void Function(String id) onSwipeDelete;
  final void Function(String id) onUndoDelete;

  List<CalendarEvent> get _visibleEvents =>
      dayEvents.where((e) => !pendingDeleteIds.contains(e.id)).toList();

  int? _parseHour(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    return int.tryParse(parts[0]);
  }

  int? _parseMinute(String time) {
    final parts = time.split(':');
    if (parts.length < 2) return null;
    return int.tryParse(parts[1]);
  }

  void _createEventAt(BuildContext context, WidgetRef ref) {
    if (familyId == null) return;
    showEventFormDialog(context, ref, familyId: familyId!, initialDate: selectedDay);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final untimedEvents = _visibleEvents.where((e) => e.time == null).toList();
    final timedEvents = _visibleEvents.where((e) => e.time != null).toList();

    // Group timed events by hour so overlapping events share row width.
    final Map<int, List<CalendarEvent>> byHour = {};
    for (final event in timedEvents) {
      final hour = _parseHour(event.time!);
      if (hour == null) continue;
      byHour.putIfAbsent(hour, () => []).add(event);
    }

    final now = DateTime.now();
    final isToday = isSameDay(selectedDay, now);
    final nowOffset = now.hour * _hourHeight + (now.minute / 60) * _hourHeight;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
      children: [
        PremiumPageTitle(
          title: 'Day',
          subtitle: DateFormat.yMMMEd().format(selectedDay),
        ),
        const SizedBox(height: 18),
        if (untimedEvents.isNotEmpty) ...[
          FrostedPanel(
            borderRadius: 20,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'All day',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...untimedEvents.map(
                  (event) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _EventRow(
                      event: event,
                      memberById: memberById,
                      pendingDeleteIds: pendingDeleteIds,
                      onSwipeDelete: onSwipeDelete,
                      onUndoDelete: onUndoDelete,
                      showDate: false,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        LayoutBuilder(
          builder: (context, constraints) {
            const timeColumnWidth = 56.0;
            final laneWidth = constraints.maxWidth - timeColumnWidth - 8;
            return SizedBox(
              height: _hourHeight * 24,
              child: Stack(
                children: [
                  Column(
                    children: List.generate(24, (hour) {
                      final label = DateFormat.j().format(
                        DateTime(2020, 1, 1, hour),
                      );
                      return GestureDetector(
                        onTap: () => _createEventAt(context, ref),
                        child: Container(
                          height: _hourHeight,
                          decoration: const BoxDecoration(
                            border: Border(top: BorderSide(color: kinlyLine)),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 56,
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    top: 4,
                                    right: 8,
                                  ),
                                  child: Text(
                                    label,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: kinlyMuted),
                                  ),
                                ),
                              ),
                              const Expanded(child: SizedBox.shrink()),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                  ...byHour.entries.expand((entry) {
                    final hour = entry.key;
                    final events = entry.value;
                    final slotWidth = events.isEmpty
                        ? 0.0
                        : laneWidth / events.length;
                    return events.asMap().entries.map((indexed) {
                      final index = indexed.key;
                      final event = indexed.value;
                      final minute = _parseMinute(event.time!) ?? 0;
                      final top =
                          hour * _hourHeight + (minute / 60) * _hourHeight;
                      final colors = _memberColorsForEvent(event, memberById);
                      final color = colors.isEmpty ? kinlyGreen : colors.first;
                      return Positioned(
                        top: top,
                        height: _hourHeight - 4,
                        left: timeColumnWidth + index * slotWidth,
                        width: slotWidth - 4,
                        child: GestureDetector(
                          onTap: () =>
                              showEventDetailSheet(context, ref, event: event),
                          child: UndoDismissible(
                            dismissibleKey: ValueKey(event.id),
                            message: 'Event deleted.',
                            onDismissedImmediately: () =>
                                onSwipeDelete(event.id),
                            onConfirmedDismiss: () => ref
                                .read(calendarRepositoryProvider)
                                .deleteEvent(event.id),
                            onUndo: () => onUndoDelete(event.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                border: Border(
                                  left: BorderSide(color: color, width: 3),
                                ),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                event.title,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: kinlyInk,
                                      fontWeight: FontWeight.w700,
                                    ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ),
                        ),
                      );
                    });
                  }),
                  if (isToday)
                    Positioned(
                      top: nowOffset,
                      left: timeColumnWidth,
                      right: 0,
                      child: Container(height: 2, color: Colors.redAccent),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _AgendaView extends StatelessWidget {
  const _AgendaView({
    required this.title,
    required this.subtitle,
    required this.events,
    required this.memberById,
    required this.pendingDeleteIds,
    required this.onSwipeDelete,
    required this.onUndoDelete,
    this.showDate = false,
  });

  final String title;
  final String subtitle;
  final List<CalendarEvent> events;
  final Map<String, FamilyMember> memberById;
  final Set<String> pendingDeleteIds;
  final void Function(String id) onSwipeDelete;
  final void Function(String id) onUndoDelete;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
      children: [
        PremiumPageTitle(title: title, subtitle: subtitle),
        const SizedBox(height: 18),
        if (events.isEmpty)
          const EmptyStatePanel(
            title: 'Nothing planned yet',
            body: 'The next plans you add will show up here.',
            icon: PhosphorIconsRegular.calendarBlank,
          )
        else
          ...events.map(
            (event) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _EventRow(
                event: event,
                memberById: memberById,
                pendingDeleteIds: pendingDeleteIds,
                onSwipeDelete: onSwipeDelete,
                onUndoDelete: onUndoDelete,
                showDate: showDate,
              ),
            ),
          ),
      ],
    );
  }
}

class _EventRow extends ConsumerWidget {
  const _EventRow({
    required this.event,
    required this.memberById,
    required this.pendingDeleteIds,
    required this.onSwipeDelete,
    required this.onUndoDelete,
    required this.showDate,
  });

  final CalendarEvent event;
  final Map<String, FamilyMember> memberById;
  final Set<String> pendingDeleteIds;
  final void Function(String id) onSwipeDelete;
  final void Function(String id) onUndoDelete;
  final bool showDate;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pendingDeleteIds.contains(event.id)) return const SizedBox.shrink();
    final colors = _memberColorsForEvent(event, memberById);
    final memberNames = event.memberIds
        .map((id) => memberById[id]?.displayName)
        .whereType<String>()
        .join(', ');
    final myId = ref.watch(myMembershipProvider).valueOrNull?.id;
    final canDelete = event.createdBy == null || event.createdBy == myId;

    final card = PremiumListCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        leading: Container(
          width: 12,
          height: double.infinity,
          decoration: BoxDecoration(
            color: colors.isEmpty ? kinlyGreen : colors.first,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        title: Text(
          event.title,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(
            [
              if (showDate) DateFormat.yMMMEd().format(event.date),
              if (event.time != null) event.time!,
              if (memberNames.isNotEmpty) memberNames,
              if (event.notes != null && event.notes!.isNotEmpty)
                event.notes!,
            ].join(' • '),
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        trailing: const Icon(PhosphorIconsRegular.caretRight),
        onTap: () => showEventDetailSheet(context, ref, event: event),
      ),
    );

    // Only the event's creator can swipe-to-delete it (server-side RLS
    // enforces this too); everyone else just sees a normal, non-dismissible
    // row.
    if (!canDelete) return card;

    return UndoDismissible(
      dismissibleKey: ValueKey(event.id),
      message: 'Event deleted.',
      onDismissedImmediately: () => onSwipeDelete(event.id),
      onConfirmedDismiss: () =>
          ref.read(calendarRepositoryProvider).deleteEvent(event.id),
      onUndo: () => onUndoDelete(event.id),
      child: card,
    );
  }
}

List<Color> _memberColorsForEvent(
  CalendarEvent event,
  Map<String, FamilyMember> memberById,
) {
  return event.memberIds
      .map((id) => memberById[id])
      .whereType<FamilyMember>()
      .map((m) => colorFromHex(m.color))
      .toList();
}
