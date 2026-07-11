import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../chat/presentation/chat_providers.dart';
import '../../family/presentation/family_providers.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasUnreadMessages = ref.watch(hasUnreadMessagesProvider);
    final members = ref.watch(familyMembersProvider).valueOrNull ?? const [];

    final gridItems = [
      (
        icon: PhosphorIconsRegular.checkSquareOffset,
        label: 'Chores',
        route: '/tasks',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.shoppingBagOpen,
        label: 'Shopping List',
        route: '/shopping',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.confetti,
        label: 'Memories',
        route: '/moments',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.receipt,
        label: 'Bills',
        route: '/bills',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.lockKey,
        label: 'Vault',
        route: '/documents',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.folderOpen,
        label: 'Documents',
        route: '/documents',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.chatCircleDots,
        label: 'Family Chat',
        route: '/chat',
        showUnreadDot: hasUnreadMessages,
      ),
      (
        icon: PhosphorIconsRegular.usersThree,
        label: 'Family Members',
        route: '/settings',
        showUnreadDot: false,
      ),
      (
        icon: PhosphorIconsRegular.gearSix,
        label: 'Settings',
        route: '/notifications',
        showUnreadDot: false,
      ),
    ];

    final moreLinks = [
      (
        icon: PhosphorIconsRegular.sparkle,
        title: 'Premium',
        subtitle: 'Unlock Plus and Premium plans for your family',
        route: '/go-ad-free',
      ),
      (
        icon: PhosphorIconsRegular.pencilSimpleLine,
        title: 'Whiteboard',
        subtitle: 'A shared sketch pad for quick notes and doodles',
        route: '/whiteboard',
      ),
      (
        icon: PhosphorIconsRegular.image,
        title: 'Photos',
        subtitle: 'A shared family album for every memory',
        route: '/photos',
      ),
      (
        icon: PhosphorIconsRegular.question,
        title: 'Help',
        subtitle: 'Tips, support, and guidance',
        route: '/help',
      ),
    ];

    return PremiumScaffold(
      appBar: AppBar(
        title: const Text('More'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(child: _MemberStack(members: members)),
          ),
        ],
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
          children: [
            Text('More', style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 6),
            Text(
              'Everything else that keeps the family in sync.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: kinlyMuted,
              ),
            ),
            const SizedBox(height: 22),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: gridItems.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.88,
              ),
              itemBuilder: (context, index) {
                final item = gridItems[index];
                return _GridTile(
                      icon: item.icon,
                      label: item.label,
                      showUnreadDot: item.showUnreadDot,
                      onTap: () => context.push(item.route),
                    )
                    .animate(delay: Duration(milliseconds: 20 * index))
                    .fadeIn(duration: 200.ms)
                    .slideY(begin: 0.08, end: 0, curve: Curves.easeOutCubic);
              },
            ),
            const SizedBox(height: 24),
            _FamilySnapshotCard(memberCount: members.length),
            const SizedBox(height: 24),
            Text('More links', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            ...moreLinks.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _MoreRow(
                  icon: item.icon,
                  title: item.title,
                  subtitle: item.subtitle,
                  onTap: () => context.push(item.route),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MemberStack extends StatelessWidget {
  const _MemberStack({required this.members});

  final List<dynamic> members;

  @override
  Widget build(BuildContext context) {
    final shown = members.take(3).length;
    if (shown == 0) return const SizedBox.shrink();
    return SizedBox(
      width: shown * 16.0 + 20,
      height: 32,
      child: Stack(
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * 16.0,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: kinlyMist,
                  shape: BoxShape.circle,
                  border: Border.all(color: kinlyCream, width: 2),
                ),
                alignment: Alignment.center,
                child: Text(
                  (members[i].displayName as String).isNotEmpty
                      ? (members[i].displayName as String)[0].toUpperCase()
                      : '?',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: kinlyGreenDeep,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _GridTile extends StatelessWidget {
  const _GridTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.showUnreadDot = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showUnreadDot;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFDFAF5),
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kinlyLine),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: kinlyMist,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(icon, color: kinlyGreenDeep, size: 22),
                  ),
                  if (showUnreadDot)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: kinlyInk,
                    fontWeight: FontWeight.w700,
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

class _FamilySnapshotCard extends StatelessWidget {
  const _FamilySnapshotCard({required this.memberCount});

  final int memberCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: kinlyOlive,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Family Snapshot',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'All good! $memberCount ${memberCount == 1 ? 'member' : 'members'} in sync',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            PhosphorIconsDuotone.houseLine,
            color: Colors.white.withValues(alpha: 0.9),
            size: 44,
          ),
        ],
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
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
    return PremiumListCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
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
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const Icon(PhosphorIconsRegular.caretRight, color: kinlyMuted),
            ],
          ),
        ),
      ),
    );
  }
}
