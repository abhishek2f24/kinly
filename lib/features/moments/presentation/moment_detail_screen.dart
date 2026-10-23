import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../domain/moment.dart';
import 'moments_screen.dart' show showMomentFormSheet;

/// Big, website-style countdown: Days / Hours / Minutes / Seconds in four
/// boxes, ticking live every second while this screen is open.
class MomentDetailScreen extends ConsumerStatefulWidget {
  const MomentDetailScreen({super.key, required this.moment});

  final Moment moment;

  @override
  ConsumerState<MomentDetailScreen> createState() =>
      _MomentDetailScreenState();
}

class _MomentDetailScreenState extends ConsumerState<MomentDetailScreen> {
  Timer? _ticker;
  int _months = 0;
  Duration _remaining = Duration.zero;
  DateTime _target = DateTime.now();

  @override
  void initState() {
    super.initState();
    _recompute();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _recompute());
  }

  void _recompute() {
    final moment = widget.moment;
    final now = DateTime.now();
    _target = nextOccurrence(moment.targetDate, moment.recurring, now);
    if (_target.isBefore(now) || _target.isAtSameMomentAs(now)) {
      if (!mounted) return;
      setState(() {
        _months = 0;
        _remaining = Duration.zero;
      });
      return;
    }

    // Calendar-aware months (like a website countdown), then the exact
    // remaining Days/Hours/Minutes/Seconds after subtracting whole months.
    var months = (_target.year - now.year) * 12 + (_target.month - now.month);
    var monthMark = DateTime(
      now.year,
      now.month + months,
      now.day,
      now.hour,
      now.minute,
      now.second,
    );
    if (monthMark.isAfter(_target)) {
      months -= 1;
      monthMark = DateTime(
        now.year,
        now.month + months,
        now.day,
        now.hour,
        now.minute,
        now.second,
      );
    }
    if (!mounted) return;
    setState(() {
      _months = months;
      _remaining = _target.difference(monthMark);
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final moment = widget.moment;
    final days = _remaining.inDays;
    final hours = _remaining.inHours % 24;
    final minutes = _remaining.inMinutes % 60;
    final seconds = _remaining.inSeconds % 60;
    final isToday = _months == 0 && _remaining == Duration.zero;

    return PremiumScaffold(
      appBar: AppBar(
        title: Text(moment.title),
        actions: [
          IconButton(
            icon: const Icon(PhosphorIconsRegular.pencilSimple),
            onPressed: () => showMomentFormSheet(
              context,
              ref,
              familyId: moment.familyId,
              existing: moment,
            ),
          ),
        ],
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Center(
              child: Text(moment.icon, style: const TextStyle(fontSize: 64)),
            ),
            const SizedBox(height: 12),
            Center(
              child: Text(
                moment.customMessage ?? moment.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 6),
            Center(
              child: Text(
                DateFormat.yMMMEd().format(_target),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
            const SizedBox(height: 28),
            if (isToday)
              Center(
                child: Text(
                  "It's today! 🎉",
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(color: kinlyGreenDeep),
                ),
              )
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _CountdownBox(value: _months, label: 'Months'),
                    const SizedBox(width: 10),
                    _CountdownBox(value: days, label: 'Days'),
                    const SizedBox(width: 10),
                    _CountdownBox(value: hours, label: 'Hrs'),
                    const SizedBox(width: 10),
                    _CountdownBox(value: minutes, label: 'Min'),
                    const SizedBox(width: 10),
                    _CountdownBox(value: seconds, label: 'Sec'),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CountdownBox extends StatelessWidget {
  const _CountdownBox({required this.value, required this.label});

  final int value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: kinlyMist,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            value.toString().padLeft(2, '0'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: kinlyGreenDeep,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}
