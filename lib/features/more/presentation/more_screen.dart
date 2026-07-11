import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../chat/presentation/chat_providers.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnreadMessages = ref.watch(hasUnreadMessagesProvider);

    const primaryItems = [
      (
        icon: PhosphorIconsRegular.sparkle,
        title: 'Premium',
        subtitle: 'Unlock Plus and Premium plans for your family',
        route: '/go-ad-free',
      ),
      (
        icon: PhosphorIconsRegular.checkSquareOffset,
        title: 'Tasks',
        subtitle: 'Chores, reminders, and recurring routines',
        route: '/tasks',
      ),
      (
        icon: PhosphorIconsRegular.shoppingBagOpen,
        title: 'Shopping lists',
        subtitle: 'Groceries, household supplies, and store runs',
        route: '/shopping',
      ),
      (
        icon: PhosphorIconsRegular.receipt,
        title: 'Expenses',
        subtitle: 'Shared spending, balances, and settle-up notes',
        route: '/expenses',
      ),
      (
        icon: PhosphorIconsRegular.pencilSimpleLine,
        title: 'Whiteboard',
        subtitle: 'A shared sketch pad for quick notes and doodles',
        route: '/whiteboard',
      ),
      (
        icon: PhosphorIconsRegular.confetti,
        title: 'Moments',
        subtitle: 'Countdowns to birthdays, trips, and milestones',
        route: '/moments',
      ),
      (
        icon: PhosphorIconsRegular.receipt,
        title: 'Bills',
        subtitle: 'EMIs, due dates, and recurring bills',
        route: '/bills',
      ),
      (
        icon: PhosphorIconsRegular.image,
        title: 'Photos',
        subtitle: 'A shared family album for every memory',
        route: '/photos',
      ),
      (
        icon: PhosphorIconsRegular.folderOpen,
        title: 'Documents',
        subtitle: 'A shared vault for important family files',
        route: '/documents',
      ),
      (
        icon: PhosphorIconsRegular.chatCircleDots,
        title: 'Chat',
        subtitle: 'A group chat just for your family',
        route: '/chat',
      ),
    ];

    const secondaryItems = [
      (
        icon: PhosphorIconsRegular.usersThree,
        title: 'Family & profile',
        subtitle: 'Invite members, manage your profile, and family settings',
        route: '/settings',
      ),
      (
        icon: PhosphorIconsRegular.gearSix,
        title: 'Calendar settings',
        subtitle: 'Coming soon',
        route: '',
      ),
      (
        icon: PhosphorIconsRegular.bellSimple,
        title: 'Notifications',
        subtitle: 'Choose what family activity notifies you',
        route: '/notifications',
      ),
      (
        icon: PhosphorIconsRegular.downloadSimple,
        title: 'Import calendar',
        subtitle: 'Coming soon',
        route: '',
      ),
      (
        icon: PhosphorIconsRegular.question,
        title: 'Help',
        subtitle: 'Tips, support, and guidance',
        route: '/help',
      ),
    ];

    return PremiumScaffold(
      appBar: AppBar(title: const Text('More')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
          children: [
            const PremiumPageTitle(
              title: 'Everything else that keeps the family in sync',
              subtitle:
                  'Shortcuts to the tools you open less often, but still rely on.',
            ),
            const SizedBox(height: 20),
            const PremiumSectionTitle(
              title: 'Family tools',
              subtitle: 'Daily helpers beyond the calendar.',
            ),
            const SizedBox(height: 10),
            ...primaryItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child:
                    _MoreRow(
                          icon: item.icon,
                          title: item.title,
                          subtitle: item.subtitle,
                          enabled: true,
                          showUnreadDot:
                              item.route == '/chat' && hasUnreadMessages,
                          onTap: () => context.push(item.route),
                        )
                        .animate()
                        .fadeIn(duration: 180.ms)
                        .slideY(
                          begin: 0.08,
                          end: 0,
                          curve: Curves.easeOutCubic,
                        ),
              ),
            ),
            const SizedBox(height: 10),
            const PremiumSectionTitle(
              title: 'Settings',
              subtitle: 'Where the next layer of polish and control will live.',
            ),
            const SizedBox(height: 10),
            ...secondaryItems.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _MoreRow(
                  icon: item.icon,
                  title: item.title,
                  subtitle: item.subtitle,
                  enabled: item.route.isNotEmpty,
                  onTap: item.route.isEmpty
                      ? null
                      : () => context.push(item.route),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
    this.showUnreadDot = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback? onTap;
  final bool showUnreadDot;

  @override
  Widget build(BuildContext context) {
    return PremiumListCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: enabled ? kinlyMist : kinlySoft,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      icon,
                      color: enabled ? kinlyGreenDeep : kinlyMuted,
                    ),
                  ),
                  if (showUnreadDot)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: enabled ? kinlyInk : kinlyMuted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Icon(
                enabled
                    ? PhosphorIconsRegular.caretRight
                    : PhosphorIconsRegular.lockKey,
                color: kinlyMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
