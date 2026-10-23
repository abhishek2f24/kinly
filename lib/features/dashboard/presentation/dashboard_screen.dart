import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../bills/domain/bill.dart';
import '../../bills/presentation/bills_providers.dart';
import '../../calendar/presentation/calendar_providers.dart';
import '../../calendar/presentation/event_form_dialog.dart';
import '../../expenses/presentation/expense_form_dialog.dart';
import '../../expenses/presentation/expenses_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../../shopping/presentation/shopping_form_dialog.dart';
import '../../tasks/domain/task_item.dart';
import '../../tasks/presentation/task_form_dialog.dart';
import 'onboarding_tour.dart';
import '../../moments/domain/moment.dart';
import '../../moments/presentation/moments_providers.dart';
import '../../moments/presentation/moments_screen.dart' show momentCountdownLabel;
import '../../monetization/presentation/banner_ad_widget.dart';
import '../../shopping/presentation/shopping_providers.dart';
import '../../tasks/presentation/tasks_providers.dart';
import '../../whiteboard/domain/whiteboard_stroke.dart';
import '../../whiteboard/presentation/whiteboard_providers.dart';
import '../../whiteboard/presentation/whiteboard_widget_preference.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _askedThisSession = false;
  bool _onboardingCheckedThisSession = false;

  Future<void> _maybeAskWhiteboardPermission() async {
    if (_askedThisSession) return;
    final preference = await ref.read(whiteboardWidgetPreferenceProvider.future);
    if (preference != null || !mounted) return;
    _askedThisSession = true;
    final allow = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('Whiteboard on your homepage?'),
        content: const Text(
          'Kinly can show a shared family whiteboard widget right on your '
          "homepage, so everyone sees notes and doodles at a glance. You can "
          'change this later in More.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('No thanks'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Yes, show it'),
          ),
        ],
      ),
    );
    if (allow != null) {
      await setWhiteboardWidgetEnabled(ref, allow);
    }
  }

  Future<void> _maybeShowCelebration() async {
    final today = ref.read(todaysMomentsProvider);
    if (today.isEmpty || !mounted) return;

    final prefs = await SharedPreferences.getInstance();
    final todayKey = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final shownKey = 'celebration_shown_$todayKey';
    if (prefs.getBool(shownKey) == true || !mounted) return;
    await prefs.setBool(shownKey, true);

    for (final moment in today) {
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('${moment.icon} It\'s ${moment.title}!'),
          content: Text(
            moment.customMessage ??
                'Today is ${moment.title} — celebrate with your family!',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Yay!'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _runFirstRunPrompts() async {
    if (!_onboardingCheckedThisSession) {
      _onboardingCheckedThisSession = true;
      await maybeShowOnboardingTour(context);
    }
    await _maybeAskWhiteboardPermission();
    await _maybeShowCelebration();
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _runFirstRunPrompts(),
    );
    final membership = ref.watch(myMembershipProvider).valueOrNull;
    final members = ref.watch(familyMembersProvider).valueOrNull ?? [];
    final incompleteTasks = ref.watch(incompleteTasksTodayProvider);
    final upcomingEvents = ref.watch(upcomingEventsProvider);
    final unpurchasedItems = ref.watch(unpurchasedShoppingItemsProvider);
    final expenses = ref.watch(expensesStreamProvider).valueOrNull ?? [];
    final recentActivity =
        ref.watch(recentActivityStreamProvider).valueOrNull ?? [];
    final whiteboardStrokes =
        ref.watch(whiteboardStrokesStreamProvider).valueOrNull ?? [];
    final nextMoment = ref.watch(nextMomentProvider);
    final soonBills = ref.watch(soonBillsProvider);

    final now = DateTime.now();
    final todayDate = DateFormat('EEEE, d MMM').format(now);
    final todaySpend = expenses.fold<double>(0, (sum, e) => sum + e.amount);
    final greeting = _greetingFor(now);
    final firstName = membership?.displayName.split(' ').first ?? 'there';
    final allTasks = ref.watch(tasksStreamProvider).valueOrNull ?? [];
    final todayTasks = allTasks.where((t) {
      if (t.dueDate == null) return true;
      final due = DateTime(t.dueDate!.year, t.dueDate!.month, t.dueDate!.day);
      final today = DateTime(now.year, now.month, now.day);
      return !due.isAfter(today);
    }).toList();
    final completedToday = todayTasks.where((t) => t.isComplete).length;

    return PremiumScaffold(
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$greeting, $firstName',
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: kinlyMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        todayDate,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => context.push('/search'),
                  icon: const Icon(PhosphorIconsRegular.magnifyingGlass),
                ),
                GestureDetector(
                  onTap: () => context.push('/settings'),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: MemberAvatarStack(members: members),
                  ),
                ),
              ],
            ),
            if (membership != null) ...[
              const SizedBox(height: 16),
              _QuickActionsRow(
                familyId: membership.familyId,
                members: members,
              ),
            ],
            const SizedBox(height: 18),
            _TopPrioritiesCard(
              tasks: incompleteTasks.take(4).toList(),
            ).animate().fadeIn(duration: 260.ms).slideY(begin: 0.04, end: 0),
            const SizedBox(height: 18),
            if (todayTasks.isNotEmpty)
              _FamilyProgressCard(
                completed: completedToday,
                total: todayTasks.length,
              ).animate().fadeIn(duration: 280.ms).slideY(begin: 0.04, end: 0),
            if (todayTasks.isNotEmpty) const SizedBox(height: 18),
            _AgendaBlock(
              title: "Today's schedule",
              emptyTitle: 'Your day is open',
              emptyBody:
                  'No plans yet. Add an event and the day will start taking shape.',
              footer: TextButton(
                onPressed: () => context.go('/calendar'),
                child: const Text('Open calendar'),
              ),
              children: [
                ...upcomingEvents
                    .take(4)
                    .map(
                      (event) => _AgendaRow(
                        icon: PhosphorIconsRegular.calendarCheck,
                        title: event.title,
                        subtitle: [
                          DateFormat.yMMMd().format(event.date),
                          if (event.time != null) event.time!,
                        ].join(' • '),
                        onTap: () => context.go('/calendar'),
                      ),
                    ),
              ],
            ).animate().fadeIn(duration: 300.ms).slideY(begin: 0.04, end: 0),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _MiniPanel(
                    title: 'Shopping',
                    value: '${unpurchasedItems.length}',
                    subtitle: unpurchasedItems.isEmpty
                        ? 'Nothing urgent'
                        : '${unpurchasedItems.first.name} first',
                    icon: PhosphorIconsRegular.shoppingBagOpen,
                    onTap: () => context.push('/shopping'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MiniPanel(
                    title: 'Spend',
                    value: '₹${todaySpend.toStringAsFixed(0)}',
                    subtitle: expenses.isEmpty
                        ? 'No family expenses yet'
                        : 'Shared this period',
                    icon: PhosphorIconsRegular.receipt,
                    onTap: () => context.push('/expenses'),
                  ),
                ),
              ],
            ),
            if (ref.watch(whiteboardWidgetPreferenceProvider).valueOrNull ==
                true) ...[
              const SizedBox(height: 18),
              _WhiteboardPreviewCard(strokes: whiteboardStrokes),
            ],
            if (nextMoment != null &&
                !nextOccurrence(
                  nextMoment.targetDate,
                  nextMoment.recurring,
                  DateTime.now(),
                ).isAfter(DateTime.now().add(const Duration(days: 7)))) ...[
              const SizedBox(height: 18),
              _MomentTeaserCard(moment: nextMoment),
            ],
            if (soonBills.isNotEmpty) ...[
              const SizedBox(height: 18),
              _BillsTeaserCard(bills: soonBills),
            ],
            const SizedBox(height: 18),
            PremiumListCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PremiumSectionTitle(
                    title: 'Recent activity',
                    action: TextButton(
                      onPressed: () => context.go('/activity-tab'),
                      child: const Text('See all'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (recentActivity.isEmpty)
                    const Text('Changes from your family will appear here.')
                  else
                    ...recentActivity
                        .take(4)
                        .map(
                          (entry) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _FeedRow(
                              title: entry.summary,
                              subtitle: DateFormat.MMMd().add_jm().format(
                                entry.createdAt,
                              ),
                            ),
                          ),
                        ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Center(child: KinlyBannerAd()),
          ],
        ),
      ),
    );
  }
}

String _greetingFor(DateTime time) {
  if (time.hour < 12) return 'Good morning';
  if (time.hour < 17) return 'Good afternoon';
  return 'Good evening';
}

class _TopPrioritiesCard extends ConsumerWidget {
  const _TopPrioritiesCard({required this.tasks});

  final List<TaskItem> tasks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumSectionTitle(
            title: 'Top Priorities',
            action: TextButton(
              onPressed: () => context.push('/tasks'),
              child: const Text('See all'),
            ),
          ),
          const SizedBox(height: 8),
          if (tasks.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Nothing urgent — add a chore or reminder.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            ...tasks.map(
              (task) => _PriorityRow(
                task: task,
                onToggle: (value) => ref
                    .read(tasksRepositoryProvider)
                    .setComplete(task.id, value),
              ),
            ),
        ],
      ),
    );
  }
}

class _PriorityRow extends StatelessWidget {
  const _PriorityRow({required this.task, required this.onToggle});

  final TaskItem task;
  final void Function(bool value) onToggle;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => onToggle(true),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            _AnimatedCheckbox(
              value: task.isComplete,
              onChanged: onToggle,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                task.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
            if (task.assigneeId != null) ...[
              const SizedBox(width: 8),
              const Icon(
                PhosphorIconsRegular.userCircle,
                size: 16,
                color: kinlyMuted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AnimatedCheckbox extends StatelessWidget {
  const _AnimatedCheckbox({required this.value, required this.onChanged});

  final bool value;
  final void Function(bool value) onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: 200.ms,
        curve: Curves.easeOutBack,
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: value ? kinlyGreen : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: value ? kinlyGreen : kinlyLine,
            width: 1.6,
          ),
        ),
        child: value
            ? const Icon(PhosphorIconsBold.check, size: 15, color: Colors.white)
            : null,
      ),
    );
  }
}

class _FamilyProgressCard extends StatelessWidget {
  const _FamilyProgressCard({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : completed / total;
    return PremiumListCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Family Progress',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              Text(
                '${(ratio * 100).round()}%',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: kinlyGreenDeep,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '$completed of $total tasks completed',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: ratio),
              duration: 500.ms,
              curve: Curves.easeOutCubic,
              builder: (context, animatedRatio, _) => LinearProgressIndicator(
                value: animatedRatio,
                minHeight: 10,
                backgroundColor: kinlyMist,
                color: kinlyGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AgendaBlock extends StatelessWidget {
  const _AgendaBlock({
    required this.title,
    required this.emptyTitle,
    required this.emptyBody,
    required this.children,
    this.footer,
  });

  final String title;
  final String emptyTitle;
  final String emptyBody;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final visibleChildren = children
        .where((child) => child != const SizedBox.shrink())
        .toList();
    return PremiumListCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PremiumSectionTitle(title: title),
          const SizedBox(height: 12),
          if (visibleChildren.isEmpty)
            EmptyStatePanel(
              title: emptyTitle,
              body: emptyBody,
              icon: PhosphorIconsRegular.sparkle,
            )
          else
            ...visibleChildren,
          if (footer != null) ...[
            const SizedBox(height: 8),
            Align(alignment: Alignment.centerRight, child: footer!),
          ],
        ],
      ),
    );
  }
}

class _AgendaRow extends StatelessWidget {
  const _AgendaRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kinlyMist,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 20, color: kinlyGreenDeep),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 3),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(
              PhosphorIconsRegular.arrowRight,
              color: kinlyMuted,
              size: 18,
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPanel extends StatelessWidget {
  const _MiniPanel({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kinlyMist,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: kinlyGreenDeep),
            ),
            const SizedBox(height: 18),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 6),
            Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _MomentTeaserCard extends StatelessWidget {
  const _MomentTeaserCard({required this.moment});

  final Moment moment;

  @override
  Widget build(BuildContext context) {
    final label = momentCountdownLabel(moment, DateTime.now());
    return PremiumListCard(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: () => context.push('/moments'),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: kinlyMist,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(moment.icon, style: const TextStyle(fontSize: 26)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    moment.title,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    label,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: kinlyGreenDeep),
                  ),
                ],
              ),
            ),
            const Icon(PhosphorIconsRegular.arrowRight, color: kinlyMuted),
          ],
        ),
      ),
    );
  }
}

class _BillsTeaserCard extends StatelessWidget {
  const _BillsTeaserCard({required this.bills});

  final List<Bill> bills;

  String _dueLabel(Bill bill) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(bill.dueDate.year, bill.dueDate.month, bill.dueDate.day);
    final diff = due.difference(today).inDays;
    if (diff < 0) return '${-diff}d overdue';
    if (diff == 0) return 'Due today';
    return 'Due in ${diff}d';
  }

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: () => context.push('/bills'),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PremiumSectionTitle(
              title: 'Bills due soon',
              action: const Icon(
                PhosphorIconsRegular.arrowRight,
                color: kinlyMuted,
              ),
            ),
            const SizedBox(height: 10),
            ...bills.map(
              (bill) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        bill.title,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ),
                    Text(
                      _dueLabel(bill),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: kinlyGreenDeep),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhiteboardPreviewCard extends StatelessWidget {
  const _WhiteboardPreviewCard({required this.strokes});

  final List<WhiteboardStroke> strokes;

  @override
  Widget build(BuildContext context) {
    final isEmpty = strokes.isEmpty;
    return PremiumListCard(
      padding: const EdgeInsets.all(16),
      child: InkWell(
        onTap: () => context.push('/whiteboard'),
        borderRadius: BorderRadius.circular(20),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 64,
                height: 64,
                color: kinlyMist,
                child: isEmpty
                    ? const Icon(
                        PhosphorIconsRegular.pencilSimpleLine,
                        color: kinlyMuted,
                      )
                    : CustomPaint(
                        painter: _WhiteboardThumbnailPainter(strokes),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Family whiteboard',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isEmpty
                        ? 'Tap to sketch a note everyone can see'
                        : 'Someone left a drawing for you',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(PhosphorIconsRegular.arrowRight, color: kinlyMuted),
          ],
        ),
      ),
    );
  }
}

class _WhiteboardThumbnailPainter extends CustomPainter {
  _WhiteboardThumbnailPainter(this.strokes);

  final List<WhiteboardStroke> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    // The saved strokes use canvas coordinates from the full whiteboard
    // screen, which is much larger than this thumbnail. Normalize points
    // into the bounding box of all strokes so the mini render stays legible.
    final allPoints = strokes.expand((s) => s.points).toList();
    if (allPoints.isEmpty) return;

    var minX = allPoints.first[0];
    var maxX = allPoints.first[0];
    var minY = allPoints.first[1];
    var maxY = allPoints.first[1];
    for (final p in allPoints) {
      if (p[0] < minX) minX = p[0];
      if (p[0] > maxX) maxX = p[0];
      if (p[1] < minY) minY = p[1];
      if (p[1] > maxY) maxY = p[1];
    }
    final spanX = (maxX - minX).clamp(1, double.infinity);
    final spanY = (maxY - minY).clamp(1, double.infinity);
    final scale = (size.width / spanX < size.height / spanY)
        ? size.width / spanX
        : size.height / spanY;

    Offset map(List<double> p) => Offset(
      (p[0] - minX) * scale,
      (p[1] - minY) * scale,
    );

    for (final stroke in strokes) {
      if (stroke.points.isEmpty) continue;
      final paint = Paint()
        ..color = _colorFromHex(stroke.color)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      if (stroke.points.length == 1) {
        canvas.drawCircle(map(stroke.points.first), 1, paint);
        continue;
      }

      final path = Path()..moveTo(
        map(stroke.points.first).dx,
        map(stroke.points.first).dy,
      );
      for (final point in stroke.points.skip(1)) {
        final offset = map(point);
        path.lineTo(offset.dx, offset.dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WhiteboardThumbnailPainter oldDelegate) =>
      true;
}

Color _colorFromHex(String hex) {
  final value = hex.replaceFirst('#', '');
  return Color(int.parse('FF$value', radix: 16));
}

class _FeedRow extends StatelessWidget {
  const _FeedRow({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 10,
          height: 10,
          margin: const EdgeInsets.only(top: 6),
          decoration: const BoxDecoration(
            color: kinlyGreen,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _QuickActionsRow extends ConsumerWidget {
  const _QuickActionsRow({required this.familyId, required this.members});

  final String familyId;
  final List<FamilyMember> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actions = <(IconData, String, VoidCallback)>[
      (
        PhosphorIconsRegular.calendarPlus,
        'Event',
        () => showEventFormDialog(
          context,
          ref,
          familyId: familyId,
          initialDate: DateTime.now(),
        ),
      ),
      (
        PhosphorIconsRegular.checkSquare,
        'Task',
        () => showTaskFormDialog(context, ref, familyId: familyId),
      ),
      (
        PhosphorIconsRegular.shoppingBagOpen,
        'Shopping',
        () => showShoppingFormDialog(context, ref, familyId: familyId),
      ),
      (
        PhosphorIconsRegular.receipt,
        'Expense',
        () => showExpenseFormDialog(
          context,
          ref,
          familyId: familyId,
          members: members,
        ),
      ),
      (
        PhosphorIconsRegular.userPlus,
        'Invite',
        () => context.push('/invite-members'),
      ),
    ];

    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final (icon, label, onTap) = actions[index];
          return InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              width: 76,
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                color: kinlyMist,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: kinlyGreenDeep, size: 22),
                  const SizedBox(height: 6),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
