import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../features/calendar/presentation/event_form_dialog.dart';
import '../features/expenses/presentation/expense_form_dialog.dart';
import '../features/family/domain/family_member.dart';
import '../features/family/presentation/family_providers.dart';
import '../features/shopping/presentation/shopping_form_dialog.dart';
import '../features/tasks/presentation/task_form_dialog.dart';
import 'app_update_check.dart';
import 'premium_widgets.dart';
import 'theme.dart';

/// Guards the update check to run once per app process, not once per
/// AppShell rebuild (which happens on every tab switch).
bool _updateCheckedThisSession = false;

class AppShell extends ConsumerStatefulWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  static const _tabs = [
    (label: 'Calendar', icon: PhosphorIconsRegular.calendarDots),
    (label: 'Today', icon: PhosphorIconsRegular.sparkle),
    (label: 'Activity', icon: PhosphorIconsRegular.bellSimpleRinging),
    (label: 'More', icon: PhosphorIconsRegular.squaresFour),
  ];

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  DateTime? _lastBackPressAt;

  @override
  Widget build(BuildContext context) {
    final membership = ref.watch(myMembershipProvider).valueOrNull;
    final members = ref.watch(familyMembersProvider).valueOrNull ?? const [];
    final isOnFirstTab = widget.navigationShell.currentIndex == 0;

    if (!_updateCheckedThisSession) {
      _updateCheckedThisSession = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => maybeShowUpdatePrompt(context),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (!isOnFirstTab) {
          widget.navigationShell.goBranch(0);
          return;
        }
        // On the first tab with nothing left to pop: require a second
        // back-press within 2 seconds before actually exiting, instead of
        // dropping straight out to the phone's home screen on one press.
        final now = DateTime.now();
        final last = _lastBackPressAt;
        if (last != null && now.difference(last) < const Duration(seconds: 2)) {
          SystemNavigator.pop();
          return;
        }
        _lastBackPressAt = now;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Press back again to exit.'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: PremiumScaffold(
        extendBody: true,
        floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
        floatingActionButton: Padding(
          padding: const EdgeInsets.only(bottom: 84),
          child: FloatingActionButton(
            backgroundColor: kinlyInk,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
            ),
            onPressed: () => showQuickAddSheet(
                  context,
                  ref,
                  familyId: membership?.familyId ?? '',
                  members: members,
                ),
            child: const Icon(PhosphorIconsBold.plus, color: Colors.white),
          ),
        ),
        bottomNavigationBar: _PremiumBottomBar(
          currentIndex: widget.navigationShell.currentIndex,
          onSelect: (index) => widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          ),
        ),
        child: widget.navigationShell,
      ),
    );
  }
}

/// Opens the same "Create" sheet used by the bottom nav's `+` button.
/// [initialDate] pre-fills the Event option's date — pass the tapped
/// calendar day so tapping a date behaves the same as tapping `+`.
Future<void> showQuickAddSheet(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  required List<FamilyMember> members,
  DateTime? initialDate,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => PremiumSheetScaffold(
      title: 'Create',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _QuickAddTile(
              icon: PhosphorIconsRegular.calendarPlus,
              title: 'Event',
              subtitle: 'Plan something together',
              onTap: () {
                Navigator.of(context).pop();
                showEventFormDialog(
                  context,
                  ref,
                  familyId: familyId,
                  initialDate: initialDate ?? DateTime.now(),
                );
              },
            ),
            _QuickAddTile(
              icon: PhosphorIconsRegular.checkSquare,
              title: 'Task',
              subtitle: 'Capture a chore or reminder',
              onTap: () {
                Navigator.of(context).pop();
                showTaskFormDialog(context, ref, familyId: familyId);
              },
            ),
            _QuickAddTile(
              icon: PhosphorIconsRegular.shoppingBagOpen,
              title: 'Shopping item',
              subtitle: 'Add groceries or household needs',
              onTap: () {
                Navigator.of(context).pop();
                showShoppingFormDialog(context, ref, familyId: familyId);
              },
            ),
            _QuickAddTile(
              icon: PhosphorIconsRegular.receipt,
              title: 'Expense',
              subtitle: 'Track shared spending',
              onTap: () {
                Navigator.of(context).pop();
                showExpenseFormDialog(
                  context,
                  ref,
                  familyId: familyId,
                  members: members,
                );
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

class _PremiumBottomBar extends StatelessWidget {
  const _PremiumBottomBar({required this.currentIndex, required this.onSelect});

  final int currentIndex;
  final void Function(int index) onSelect;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: FrostedPanel(
        borderRadius: 26,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        child: Row(
          children: [
            for (var i = 0; i < AppShell._tabs.length; i++)
              _NavTab(
                label: AppShell._tabs[i].label,
                icon: AppShell._tabs[i].icon,
                selected: currentIndex == i,
                onTap: () => onSelect(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  const _NavTab({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    // Reference design: the active tab is a solid filled pill in the
    // primary accent color with light text/icon, not just a pale tint.
    final color = selected ? Colors.white : kinlyMuted;
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: AnimatedContainer(
          duration: 220.ms,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? kinlyGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickAddTile extends StatelessWidget {
  const _QuickAddTile({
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PremiumListCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: kinlyMist,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(icon, color: kinlyGreenDeep),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(
                PhosphorIconsRegular.arrowRight,
                color: kinlyMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
