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

DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  DateTime _focusedDay = _dateOnly(DateTime.now());
  DateTime _selectedDay = _dateOnly(DateTime.now());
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

          final weekStart = _selectedDay.subtract(
            Duration(days: _selectedDay.weekday - 1),
          );
          final weekDays = List.generate(
            7,
            (i) => weekStart.add(Duration(days: i)),
          );
          final selectedDayEvents = eventsForDay(_selectedDay);
          final comingUp = <CalendarEvent>[];
          for (var i = 1; i <= 21 && comingUp.length < 6; i++) {
            final day = _selectedDay.add(Duration(days: i));
            comingUp.addAll(eventsForDay(day));
          }

          return SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${DateFormat('MMM d').format(weekDays.first)} – ${DateFormat('MMM d, yyyy').format(weekDays.last)}',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: kinlyMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Month view',
                        onPressed: () => showModalBottomSheet<void>(
                          context: context,
                          useSafeArea: true,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (sheetContext) => PremiumSheetScaffold(
                            title: 'Month',
                            child: _MonthView(
                              focusedDay: _focusedDay,
                              selectedDay: _selectedDay,
                              eventsForDay: eventsForDay,
                              memberById: memberById,
                              onDaySelected: (selected, focused) {
                                setState(() {
                                  _selectedDay = _dateOnly(selected);
                                  _focusedDay = _dateOnly(focused);
                                });
                                Navigator.of(sheetContext).pop();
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
                          ),
                        ),
                        icon: const Icon(PhosphorIconsRegular.calendarDots),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                  child: _WeekStrip(
                    days: weekDays,
                    selectedDay: _selectedDay,
                    today: today,
                    eventsForDay: eventsForDay,
                    onSelect: (day) => setState(() {
                      _selectedDay = day;
                      _focusedDay = day;
                    }),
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
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
                    children: [
                      if (selectedDayEvents.isEmpty)
                        const EmptyStatePanel(
                          title: 'Nothing planned',
                          body: 'Open day. Add a family plan or reminder.',
                          icon: PhosphorIconsRegular.calendarBlank,
                        )
                      else
                        ...selectedDayEvents.map(
                          (event) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _EventCard(
                              event: event,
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
                          ),
                        ),
                      if (comingUp.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Coming Up',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => _AgendaScreen(
                                    events: weekEvents,
                                    memberById: memberById,
                                  ),
                                ),
                              ),
                              child: const Text('View all'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        ...comingUp.map(
                          (event) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: _ComingUpRow(
                              event: event,
                              memberById: memberById,
                            ),
                          ),
                        ),
                      ],
                    ],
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

class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.days,
    required this.selectedDay,
    required this.today,
    required this.eventsForDay,
    required this.onSelect,
  });

  final List<DateTime> days;
  final DateTime selectedDay;
  final DateTime today;
  final List<CalendarEvent> Function(DateTime) eventsForDay;
  final void Function(DateTime day) onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 68,
      child: Row(
        children: days.map((day) {
          final selected = isSameDay(day, selectedDay);
          final isToday = isSameDay(day, today);
          final hasEvents = eventsForDay(day).isNotEmpty;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(_dateOnly(day)),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected
                      ? kinlyGreen
                      : (isToday ? kinlyMist : Colors.transparent),
                  borderRadius: BorderRadius.circular(18),
                  border: selected
                      ? null
                      : Border.all(color: kinlyLine),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      DateFormat.E().format(day).substring(0, 3).toUpperCase(),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: selected ? Colors.white : kinlyMuted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${day.day}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: selected
                            ? Colors.white
                            : (isToday ? kinlyGreenDeep : kinlyInk),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Container(
                      width: 4,
                      height: 4,
                      decoration: BoxDecoration(
                        color: hasEvents
                            ? (selected ? Colors.white : kinlyGreenDeep)
                            : Colors.transparent,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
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

class _AgendaScreen extends ConsumerWidget {
  const _AgendaScreen({required this.events, required this.memberById});

  final List<CalendarEvent> events;
  final Map<String, FamilyMember> memberById;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PremiumScaffold(
      appBar: AppBar(title: const Text('This week')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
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
                    pendingDeleteIds: const {},
                    onSwipeDelete: (_) {},
                    onUndoDelete: (_) {},
                    showDate: true,
                  ),
                ),
              ),
          ],
        ),
      ),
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

class _EventCard extends ConsumerWidget {
  const _EventCard({
    required this.event,
    required this.memberById,
    required this.pendingDeleteIds,
    required this.onSwipeDelete,
    required this.onUndoDelete,
  });

  final CalendarEvent event;
  final Map<String, FamilyMember> memberById;
  final Set<String> pendingDeleteIds;
  final void Function(String id) onSwipeDelete;
  final void Function(String id) onUndoDelete;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (pendingDeleteIds.contains(event.id)) return const SizedBox.shrink();
    final colors = _memberColorsForEvent(event, memberById);
    final color = colors.isEmpty ? kinlyGreen : colors.first;
    final memberNames = event.memberIds
        .map((id) => memberById[id]?.displayName)
        .whereType<String>()
        .join(', ');
    final myId = ref.watch(myMembershipProvider).valueOrNull?.id;
    final canDelete = event.createdBy == null || event.createdBy == myId;

    final card = PremiumListCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => showEventDetailSheet(context, ref, event: event),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(PhosphorIconsFill.calendarCheck, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    [
                      if (event.time != null) event.time!,
                      if (memberNames.isNotEmpty) memberNames,
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(PhosphorIconsRegular.caretRight, color: kinlyMuted),
          ],
        ),
      ),
    );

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

class _ComingUpRow extends StatelessWidget {
  const _ComingUpRow({required this.event, required this.memberById});

  final CalendarEvent event;
  final Map<String, FamilyMember> memberById;

  @override
  Widget build(BuildContext context) {
    final colors = _memberColorsForEvent(event, memberById);
    final color = colors.isEmpty ? kinlyGreen : colors.first;
    return PremiumListCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              event.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: kinlyMist,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              DateFormat('E d').format(event.date).toUpperCase(),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: kinlyGreenDeep,
              ),
            ),
          ),
        ],
      ),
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
