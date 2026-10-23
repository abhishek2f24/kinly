import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import 'package:go_router/go_router.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/member_avatar.dart';
import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/notifications/notification_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/family_member.dart';
import 'family_providers.dart';

class FamilySettingsScreen extends ConsumerWidget {
  const FamilySettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familyAsync = ref.watch(currentFamilyProvider);
    final membersAsync = ref.watch(familyMembersProvider);
    final myMembership = ref.watch(myMembershipProvider).valueOrNull;

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Family & Profile')),
      child: familyAsync.when(
        data: (family) {
          if (family == null) {
            return const Center(child: Text('No family found.'));
          }

          final members = membersAsync.valueOrNull ?? <FamilyMember>[];
          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              children: [
                PremiumPageTitle(
                  title: family.name,
                  subtitle:
                      'Manage the people, invitations, and personal details behind your shared calendar.',
                ),
                const SizedBox(height: 16),
                PremiumListCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const PremiumSectionTitle(
                        title: 'Invite code',
                        subtitle:
                            'Share it once and the whole family can join.',
                      ),
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: kinlySoft,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                family.inviteCode,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(letterSpacing: 2.2),
                              ),
                            ),
                            IconButton(
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: family.inviteCode),
                                );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Invite code copied.'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(PhosphorIconsRegular.copy),
                            ),
                            IconButton(
                              onPressed: () => Share.share(
                                'Join our family "${family.name}" on Kinly. '
                                'Open: kinly://join?code=${family.inviteCode} '
                                'or enter invite code ${family.inviteCode} in the app.',
                              ),
                              icon: const Icon(
                                PhosphorIconsRegular.shareNetwork,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      PremiumActionButton(
                        label: 'Open Invite Screen',
                        icon: PhosphorIconsBold.paperPlaneTilt,
                        onPressed: () => context.push('/invite-members'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PremiumListCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: PremiumSectionTitle(
                              title: 'Members',
                              subtitle:
                                  '${members.length} people in this family',
                            ),
                          ),
                          if (myMembership != null)
                            TextButton(
                              onPressed: () => context.push('/profile'),
                              child: const Text('Edit profile'),
                            ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...members.map(
                        (member) => _MemberRow(
                          member: member,
                          isYou: myMembership?.id == member.id,
                          canPromote:
                              myMembership?.role == MemberRole.admin &&
                              member.role != MemberRole.admin,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PremiumListCard(
                  child: Column(
                    children: [
                      _ActionRow(
                        icon: PhosphorIconsRegular.userCircle,
                        title: 'Edit profile',
                        subtitle: 'Display name, role, and color',
                        onTap: () => context.push('/profile'),
                      ),
                      const Divider(height: 1),
                      _ActionRow(
                        icon: PhosphorIconsRegular.signOut,
                        title: 'Sign out',
                        subtitle: 'Switch accounts or leave this session',
                        onTap: () async {
                          await ref.read(fcmServiceProvider).deleteToken();
                          await ref.read(authRepositoryProvider).signOut();
                        },
                      ),
                      if (myMembership != null) ...[
                        const Divider(height: 1),
                        _ActionRow(
                          icon: PhosphorIconsRegular.doorOpen,
                          title: 'Leave family',
                          subtitle: 'You can rejoin later with the invite code',
                          isDestructive: true,
                          onTap: () => _showLeaveSheet(
                            context,
                            ref,
                            myMembership,
                            members,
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
              onPressed: () => ref.invalidate(currentFamilyProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showLeaveSheet(
    BuildContext context,
    WidgetRef ref,
    FamilyMember member,
    List<FamilyMember> members,
  ) {
    final adminCount = members.where((m) => m.role == MemberRole.admin).length;
    if (member.role == MemberRole.admin && adminCount <= 1) {
      return showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("You're the only admin"),
          content: const Text(
            'Please make another family member an admin before you leave, '
            'so the family always has someone who can manage it.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PremiumSheetScaffold(
        title: 'Leave family?',
        bottomAction: PremiumActionButton(
          label: 'Leave Family',
          onPressed: () async {
            await ref.read(familyRepositoryProvider).leaveFamily(member.id);
            ref.invalidate(myMembershipProvider);
            if (context.mounted) Navigator.of(context).pop();
          },
        ),
        child: const Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Text(
            'You will lose access to this family calendar, tasks, shopping lists, expenses, and event history until you join again.',
          ),
        ),
      ),
    );
  }
}

class _MemberRow extends ConsumerWidget {
  const _MemberRow({
    required this.member,
    required this.isYou,
    this.canPromote = false,
  });

  final FamilyMember member;
  final bool isYou;
  final bool canPromote;

  Future<void> _confirmPromote(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Make admin?'),
        content: Text(
          '${member.displayName} will be able to manage family settings and promote other members.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Make admin'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(familyRepositoryProvider).promoteToAdmin(member.id);
      ref.invalidate(familyMembersProvider);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update role: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          MemberAvatar(member: member, radius: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        member.displayName,
                        style: Theme.of(context).textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isYou)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: kinlyMist,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text('You'),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  member.role.name,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          if (canPromote)
            TextButton(
              onPressed: () => _confirmPromote(context, ref),
              child: const Text('Make admin'),
            ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDestructive = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDestructive;

  @override
  Widget build(BuildContext context) {
    final color = isDestructive ? const Color(0xFFC95F5F) : kinlyInk;
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isDestructive ? const Color(0xFFFFF1F1) : kinlyMist,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(
                      context,
                    ).textTheme.titleMedium?.copyWith(color: color),
                  ),
                  const SizedBox(height: 3),
                  Text(subtitle, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            const Icon(PhosphorIconsRegular.caretRight, color: kinlyMuted),
          ],
        ),
      ),
    );
  }
}
