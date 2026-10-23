import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/local_reminders.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/undo_dismissible.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/moment.dart';
import 'moment_detail_screen.dart';
import 'moments_providers.dart';

/// 9 AM local time is used as the fixed reminder time for moments.
Future<void> _scheduleMomentReminder(Moment moment, WidgetRef ref) async {
  // v1 limitation: only the next occurrence is scheduled for recurring
  // moments, not a full recurring-reschedule chain.
  final next = nextOccurrence(moment.targetDate, moment.recurring, DateTime.now());
  final taggedName = moment.taggedMemberId == null
      ? null
      : ref
          .read(familyMembersProvider)
          .valueOrNull
          ?.where((m) => m.id == moment.taggedMemberId)
          .map((m) => m.displayName)
          .cast<String?>()
          .firstOrNull;
  final body = moment.customMessage ??
      (taggedName != null
          ? 'Today is ${moment.title} — wish $taggedName!'
          : 'Today is ${moment.title}.');
  await LocalReminders.instance.scheduleReminder(
    id: LocalReminders.idFromUuid(moment.id),
    title: '${moment.icon} ${moment.title} is today!',
    body: body,
    scheduledDate: DateTime(next.year, next.month, next.day, 9),
  );
}

const _kEmojiChoices = [
  '🎉',
  '🎂',
  '💍',
  '🎓',
  '🏡',
  '✈️',
  '👶',
  '🎄',
  '❤️',
  '🥳',
];

/// Breaks a duration between [now] and [target] into months/days/hours.
class MomentCountdown {
  const MomentCountdown({
    required this.months,
    required this.days,
    required this.hours,
    required this.minutes,
    required this.isPast,
  });

  final int months;
  final int days;
  final int hours;
  final int minutes;
  final bool isPast;
}

MomentCountdown _computeCountdown(DateTime now, DateTime target) {
  final past = target.isBefore(now);
  final from = past ? target : now;
  final to = past ? now : target;

  var months = (to.year - from.year) * 12 + (to.month - from.month);
  var cursor = DateTime(
    from.year,
    from.month + months,
    from.day,
    from.hour,
    from.minute,
    from.second,
  );
  if (cursor.isAfter(to)) {
    months -= 1;
    cursor = DateTime(
      from.year,
      from.month + months,
      from.day,
      from.hour,
      from.minute,
      from.second,
    );
  }
  final remaining = to.difference(cursor);
  final days = remaining.inDays;
  final hours = remaining.inHours - (days * 24);
  final minutes = remaining.inMinutes - (remaining.inHours * 60);
  return MomentCountdown(
    months: months,
    days: days,
    hours: hours,
    minutes: minutes,
    isPast: past,
  );
}

String _dateOnlyString(DateTime date) {
  return '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

/// Renders a human-readable countdown/elapsed label for [moment] relative
/// to [now], e.g. "in 5mo 22d 3h" or "3d ago". Shared by the grid card and
/// the dashboard teaser.
bool momentIsToday(Moment moment, DateTime now) {
  final target = nextOccurrence(moment.targetDate, moment.recurring, now);
  return target.year == now.year &&
      target.month == now.month &&
      target.day == now.day;
}

String momentCountdownLabel(Moment moment, DateTime now) {
  if (momentIsToday(moment, now)) return "It's today!";
  final target = nextOccurrence(moment.targetDate, moment.recurring, now);
  final countdown = _computeCountdown(now, target);

  if (countdown.isPast && !moment.recurring) {
    final parts = <String>[];
    if (countdown.months > 0) parts.add('${countdown.months}mo');
    if (countdown.days > 0) parts.add('${countdown.days}d');
    if (parts.isEmpty) parts.add('${countdown.hours}h');
    return '${parts.join(' ')} ago';
  }

  final parts = <String>[];
  if (countdown.months > 0) parts.add('${countdown.months}mo');
  if (countdown.days > 0) parts.add('${countdown.days}d');
  parts.add('${countdown.hours}h');
  return 'in ${parts.join(' ')}';
}

class MomentsScreen extends ConsumerStatefulWidget {
  const MomentsScreen({super.key});

  @override
  ConsumerState<MomentsScreen> createState() => _MomentsScreenState();
}

class _MomentsScreenState extends ConsumerState<MomentsScreen> {
  final Set<String> _pendingDeleteIds = {};

  @override
  Widget build(BuildContext context) {
    final momentsAsync = ref.watch(momentsStreamProvider);
    final membership = ref.watch(myMembershipProvider).valueOrNull;

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Moments')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showMomentFormSheet(
          context,
          ref,
          familyId: membership?.familyId ?? '',
        ),
        icon: const Icon(PhosphorIconsBold.plus),
        label: const Text('New Moment'),
      ),
      child: momentsAsync.when(
        data: (allMoments) {
          final moments = allMoments
              .where((m) => !_pendingDeleteIds.contains(m.id))
              .toList();
          if (moments.isEmpty) {
            return EmptyStatePanel(
              title: 'No moments yet',
              body:
                  'Add a birthday, anniversary, or trip and watch the countdown.',
              icon: PhosphorIconsRegular.confetti,
              action: PremiumActionButton(
                label: 'Add Moment',
                onPressed: () => showMomentFormSheet(
                  context,
                  ref,
                  familyId: membership?.familyId ?? '',
                ),
              ),
            );
          }

          final sorted = [...moments]..sort((a, b) {
            final now = DateTime.now();
            final nextA = nextOccurrence(a.targetDate, a.recurring, now);
            final nextB = nextOccurrence(b.targetDate, b.recurring, now);
            return nextA.compareTo(nextB);
          });

          return SafeArea(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 118),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 14,
                crossAxisSpacing: 14,
                childAspectRatio: 0.78,
              ),
              itemCount: sorted.length + 1,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return const PremiumPageTitle(
                    title: 'Moments worth\ncounting down to',
                  );
                }
                final moment = sorted[index - 1];
                return _MomentCard(
                  moment: moment,
                  onSwipeDelete: () {
                    setState(() => _pendingDeleteIds.add(moment.id));
                  },
                  onUndoDelete: () {
                    if (mounted) {
                      setState(() => _pendingDeleteIds.remove(moment.id));
                    }
                  },
                );
              },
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
              onPressed: () => ref.invalidate(momentsStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _MomentCard extends ConsumerWidget {
  const _MomentCard({
    required this.moment,
    required this.onSwipeDelete,
    required this.onUndoDelete,
  });

  final Moment moment;
  final VoidCallback onSwipeDelete;
  final VoidCallback onUndoDelete;

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete moment?'),
        content: Text('"${moment.title}" will be removed for everyone.'),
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
    await ref.read(momentsRepositoryProvider).deleteMoment(moment.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final target = nextOccurrence(moment.targetDate, moment.recurring, now);
    final countdown = _computeCountdown(now, target);
    final isToday = momentIsToday(moment, now);
    final myMembership = ref.watch(myMembershipProvider).valueOrNull;
    final canDelete =
        moment.createdBy == null ||
        moment.createdBy == myMembership?.id ||
        myMembership?.role == MemberRole.admin;

    final card = PremiumListCard(
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MomentDetailScreen(moment: moment),
          ),
        ),
        onLongPress: canDelete ? () => _confirmDelete(context, ref) : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(moment.icon, style: const TextStyle(fontSize: 30)),
            const SizedBox(height: 6),
            Text(
              moment.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const Spacer(),
            if (isToday)
              Text(
                "It's today! 🎉",
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: kinlyGreenDeep),
              )
            else if (countdown.isPast && !moment.recurring)
              Text(
                momentCountdownLabel(moment, now),
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(color: kinlyGreenDeep),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _MiniStat(value: countdown.days, label: 'D'),
                  _MiniStat(value: countdown.hours, label: 'H'),
                  _MiniStat(value: countdown.minutes, label: 'M'),
                ],
              ),
            const SizedBox(height: 4),
            Text(
              DateFormat.yMMMd().format(moment.targetDate),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            if (moment.recurring) ...[
              const SizedBox(height: 6),
              PremiumIconLabel(
                icon: PhosphorIconsRegular.repeat,
                label: 'Yearly',
              ),
            ],
          ],
        ),
      ),
    );

    final dismissible = UndoDismissible(
      dismissibleKey: ValueKey(moment.id),
      message: 'Moment deleted.',
      onDismissedImmediately: onSwipeDelete,
      onConfirmedDismiss: () {
        ref.read(momentsRepositoryProvider).deleteMoment(moment.id);
      },
      onUndo: onUndoDelete,
      child: card,
    );

    return (canDelete ? dismissible : card)
        .animate()
        .fadeIn(duration: 200.ms)
        .slideY(begin: 0.05, end: 0);
  }
}

/// A single Days/Hours/Minutes stat, guaranteed to stay on one line
/// (FittedBox scales the number down rather than wrapping/overflowing)
/// regardless of value length or how narrow the grid card is.
class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            '$value',
            maxLines: 1,
            softWrap: false,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: kinlyGreenDeep,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

Future<void> showMomentFormSheet(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  Moment? existing,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => MomentFormSheet(familyId: familyId, existing: existing),
  );
}

class MomentFormSheet extends ConsumerStatefulWidget {
  const MomentFormSheet({super.key, required this.familyId, this.existing});

  final String familyId;
  final Moment? existing;

  @override
  ConsumerState<MomentFormSheet> createState() => _MomentFormSheetState();
}

class _MomentFormSheetState extends ConsumerState<MomentFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _titleController;
  late final TextEditingController _iconController;
  late final TextEditingController _messageController;
  DateTime _targetDate = DateTime.now();
  bool _recurring = false;
  bool _isSaving = false;
  String? _errorMessage;
  String? _taggedMemberId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _titleController = TextEditingController(text: existing?.title ?? '');
    _iconController = TextEditingController(text: existing?.icon ?? '🎉');
    _messageController = TextEditingController(
      text: existing?.customMessage ?? '',
    );
    _targetDate = existing?.targetDate ?? DateTime.now();
    _recurring = existing?.recurring ?? false;
    _taggedMemberId = existing?.taggedMemberId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _iconController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });
    final repo = ref.read(momentsRepositoryProvider);
    final myMembership = ref.read(myMembershipProvider).valueOrNull;
    final title = _titleController.text.trim();
    final icon = _iconController.text.trim().isEmpty
        ? '🎉'
        : _iconController.text.trim();
    try {
      final customMessage = _messageController.text.trim().isEmpty
          ? null
          : _messageController.text.trim();
      if (widget.existing == null) {
        final moment = Moment(
          id: const Uuid().v4(),
          familyId: widget.familyId,
          title: title,
          icon: icon,
          targetDate: _targetDate,
          recurring: _recurring,
          createdBy: myMembership?.id,
          taggedMemberId: _taggedMemberId,
          customMessage: customMessage,
          createdAt: DateTime.now(),
        );
        await repo.createMoment(moment);
        await _scheduleMomentReminder(moment, ref);
      } else {
        await repo.updateMoment(widget.existing!.id, {
          'title': title,
          'icon': icon,
          'target_date': _dateOnlyString(_targetDate),
          'recurring': _recurring,
          'tagged_member_id': _taggedMemberId,
          'custom_message': customMessage,
        });
        // Re-schedule under the same stable id so editing replaces (not
        // duplicates) the previously scheduled reminder.
        await _scheduleMomentReminder(
          Moment(
            id: widget.existing!.id,
            familyId: widget.existing!.familyId,
            title: title,
            icon: icon,
            targetDate: _targetDate,
            recurring: _recurring,
            createdBy: widget.existing!.createdBy,
            taggedMemberId: _taggedMemberId,
            customMessage: customMessage,
            createdAt: widget.existing!.createdAt,
          ),
          ref,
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
      title: widget.existing == null ? 'New Moment' : 'Edit Moment',
      bottomAction: PremiumActionButton(
        label: _isSaving ? 'Saving...' : 'Save Moment',
        onPressed: _isSaving ? null : _save,
      ),
      child: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          children: [
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                hintText: 'e.g. Mom\'s birthday',
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Title is required.'
                  : null,
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _iconController,
              maxLength: 4,
              decoration: const InputDecoration(labelText: 'Icon (emoji)'),
            ),
            const SizedBox(height: 4),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _kEmojiChoices
                  .map(
                    (emoji) => InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          setState(() => _iconController.text = emoji),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: kinlyMist,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(emoji, style: const TextStyle(fontSize: 20)),
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 14),
            PremiumListCard(
              child: Column(
                children: [
                  _MomentRow(
                    label: 'Date',
                    value: DateFormat.yMMMEd().format(_targetDate),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _targetDate,
                        firstDate: DateTime.now().subtract(
                          const Duration(days: 365 * 50),
                        ),
                        lastDate: DateTime.now().add(
                          const Duration(days: 365 * 50),
                        ),
                      );
                      if (picked != null) {
                        setState(() => _targetDate = picked);
                      }
                    },
                  ),
                  const Divider(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Repeats yearly'),
                    value: _recurring,
                    onChanged: (value) => setState(() => _recurring = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text('Who is this about?', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Consumer(
              builder: (context, ref, _) {
                final members =
                    ref.watch(familyMembersProvider).valueOrNull ?? const [];
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Nobody in particular'),
                      selected: _taggedMemberId == null,
                      onSelected: (_) =>
                          setState(() => _taggedMemberId = null),
                    ),
                    ...members.map(
                      (member) => ChoiceChip(
                        label: Text(member.displayName),
                        selected: _taggedMemberId == member.id,
                        onSelected: (_) =>
                            setState(() => _taggedMemberId = member.id),
                      ),
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _messageController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Custom message (optional)',
                hintText: 'e.g. Happy Birthday!! 🎉',
              ),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 14),
              Text(
                _errorMessage!,
                style: Theme.of(
                  context,
                ).textTheme.bodyMedium?.copyWith(color: const Color(0xFFC95F5F)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MomentRow extends StatelessWidget {
  const _MomentRow({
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
