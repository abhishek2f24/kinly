import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/app_shell.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../bills/presentation/bills_providers.dart';
import '../../event_comments/presentation/event_detail_sheet.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../../moments/domain/moment.dart';
import '../../moments/presentation/moments_providers.dart';
import '../domain/calendar_event.dart';
import 'calendar_providers.dart';

bool _isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// Full-day agenda: every event, bill due, and moment falling on [date],
/// in one long scrollable list. Opened when a date is tapped on the month
/// calendar.
class DayDetailScreen extends ConsumerWidget {
  const DayDetailScreen({super.key, required this.date, required this.familyId});

  final DateTime date;
  final String familyId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventsAsync = ref.watch(calendarEventsStreamProvider);
    final billsAsync = ref.watch(billsStreamProvider);
    final momentsAsync = ref.watch(momentsStreamProvider);
    final members =
        ref.watch(familyMembersProvider).valueOrNull ?? <FamilyMember>[];

    final events = (eventsAsync.valueOrNull ?? [])
        .where((e) => eventOccursOn(e, date))
        .toList();
    final bills = (billsAsync.valueOrNull ?? [])
        .where((b) => _isSameDate(b.dueDate, date))
        .toList();
    final moments = (momentsAsync.valueOrNull ?? [])
        .where((m) => _isSameDate(nextOccurrence(m.targetDate, m.recurring, date), date))
        .toList();

    final isEmpty = events.isEmpty && bills.isEmpty && moments.isEmpty;

    return PremiumScaffold(
      appBar: AppBar(title: Text(DateFormat.yMMMEd().format(date))),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showQuickAddSheet(
          context,
          ref,
          familyId: familyId,
          members: members,
          initialDate: date,
        ),
        child: const Icon(PhosphorIconsBold.plus),
      ),
      child: SafeArea(
        child: isEmpty
            ? EmptyStatePanel(
                title: 'Nothing planned',
                body: 'Nothing on the calendar for this day yet.',
                icon: PhosphorIconsRegular.calendarBlank,
                action: PremiumActionButton(
                  label: 'Add something',
                  onPressed: () => showQuickAddSheet(
                    context,
                    ref,
                    familyId: familyId,
                    members: members,
                    initialDate: date,
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 118),
                children: [
                  if (events.isNotEmpty) ...[
                    const PremiumSectionTitle(title: 'Events'),
                    const SizedBox(height: 8),
                    ...events.map(
                      (event) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _SimpleTile(
                          icon: PhosphorIconsRegular.calendarCheck,
                          title: event.title,
                          subtitle: event.time ?? 'All day',
                          onTap: () =>
                              showEventDetailSheet(context, ref, event: event),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (bills.isNotEmpty) ...[
                    const PremiumSectionTitle(title: 'Bills due'),
                    const SizedBox(height: 8),
                    ...bills.map(
                      (bill) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _SimpleTile(
                          icon: PhosphorIconsRegular.receipt,
                          title: bill.title,
                          subtitle: '₹${bill.amount.toStringAsFixed(0)}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (moments.isNotEmpty) ...[
                    const PremiumSectionTitle(title: 'Moments'),
                    const SizedBox(height: 8),
                    ...moments.map(
                      (moment) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _SimpleTile(
                          icon: PhosphorIconsRegular.confetti,
                          title: '${moment.icon} ${moment.title}',
                          subtitle: moment.recurring ? 'Yearly' : 'One-time',
                        ),
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _SimpleTile extends StatelessWidget {
  const _SimpleTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        leading: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: kinlyMist,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: kinlyGreenDeep),
        ),
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
      ),
    );
  }
}
