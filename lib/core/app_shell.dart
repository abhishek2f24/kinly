import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../features/calendar/presentation/event_form_dialog.dart';
import '../features/expenses/presentation/expense_form_dialog.dart';
import '../features/family/domain/family_member.dart';
import '../features/family/presentation/family_providers.dart';
import '../features/shopping/presentation/shopping_form_dialog.dart';
import '../features/tasks/presentation/task_form_dialog.dart';
import 'premium_widgets.dart';
import 'theme.dart';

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
        bottomNavigationBar: _PremiumBottomBar(
          currentIndex: widget.navigationShell.currentIndex,
          onSelect: (index) => widget.navigationShell.goBranch(
            index,
            initialLocation: index == widget.navigationShell.currentIndex,
          ),
          onAdd: membership == null
              ? null
              : () => showQuickAddSheet(
                  context,
                  ref,
                  familyId: membership.familyId,
                  members: members,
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
              icon: PhosphorIconsDuotone.calendarPlus,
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
              icon: PhosphorIconsDuotone.checkSquare,
              title: 'Task',
              subtitle: 'Capture a chore or reminder',
              onTap: () {
                Navigator.of(context).pop();
                showTaskFormDialog(context, ref, familyId: familyId);
              },
            ),
            _QuickAddTile(
              icon: PhosphorIconsDuotone.shoppingBagOpen,
              title: 'Shopping item',
              subtitle: 'Add groceries or household needs',
              onTap: () {
                Navigator.of(context).pop();
                showShoppingFormDialog(context, ref, familyId: familyId);
              },
            ),
            _QuickAddTile(
              icon: PhosphorIconsDuotone.receipt,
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
  const _PremiumBottomBar({
    required this.currentIndex,
    required this.onSelect,
    required this.onAdd,
  });

  final int currentIndex;
  final void Function(int index) onSelect;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      child: FrostedPanel(
        borderRadius: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          children: [
            _NavTab(
              label: AppShell._tabs[0].label,
              icon: AppShell._tabs[0].icon,
              selected: currentIndex == 0,
              onTap: () => onSelect(0),
            ),
            _NavTab(
              label: AppShell._tabs[1].label,
              icon: AppShell._tabs[1].icon,
              selected: currentIndex == 1,
              onTap: () => onSelect(1),
            ),
            Expanded(
              child: SizedBox(
                height: 62,
                child: Center(
                  child: GestureDetector(
                    onTap: onAdd,
                    child: AnimatedScale(
                      duration: 220.ms,
                      curve: Curves.easeOutBack,
                      scale: onAdd == null ? 0.95 : 1,
                      child: Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(
                          color: kinlyInk,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x2215211E),
                              blurRadius: 22,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: const Icon(
                          PhosphorIconsBold.plus,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            _NavTab(
              label: AppShell._tabs[2].label,
              icon: AppShell._tabs[2].icon,
              selected: currentIndex == 2,
              onTap: () => onSelect(2),
            ),
            _NavTab(
              label: AppShell._tabs[3].label,
              icon: AppShell._tabs[3].icon,
              selected: currentIndex == 3,
              onTap: () => onSelect(3),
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
