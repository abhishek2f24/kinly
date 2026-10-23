import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart' hide Family;
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import 'family_providers.dart';

class InviteMembersScreen extends ConsumerWidget {
  const InviteMembersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final familyAsync = ref.watch(currentFamilyProvider);
    return PremiumScaffold(
      appBar: AppBar(title: const Text('Invite Members')),
      child: familyAsync.when(
        data: (family) {
          if (family == null) {
            return const EmptyStatePanel(
              title: 'No family yet',
              body: 'Create or join a family calendar before sending invites.',
              icon: PhosphorIconsRegular.usersThree,
            );
          }

          final inviteMessage =
              'Join our family "${family.name}" on Kinly. '
              'Tap to join: kinly://join?code=${family.inviteCode} '
              'or enter code ${family.inviteCode}.';

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              children: [
                const SizedBox(height: 20),
                const Center(child: KinlyHeroArt(showEnvelope: true)),
                const SizedBox(height: 28),
                const Center(
                  child: Text(
                    'Invite your family',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: kinlyInk,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Share the link or pass along the invite code. They tap Join and the calendar is ready together.',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyLarge?.copyWith(color: kinlyMuted),
                ),
                const SizedBox(height: 28),
                PremiumListCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        family.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Invite code',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        decoration: BoxDecoration(
                          color: kinlyMist,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                family.inviteCode,
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(letterSpacing: 2),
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
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                PremiumActionButton(
                  label: 'Send Invitation',
                  icon: PhosphorIconsBold.paperPlaneTilt,
                  onPressed: () => Share.share(inviteMessage),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: inviteMessage));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Invite message copied.')),
                      );
                    }
                  },
                  child: const Text('Copy Invitation'),
                ),
                const SizedBox(height: 24),
                Text(
                  'The best experience is a share link. Until deep links are fully configured on every device, the invite code is the reliable fallback.',
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall?.copyWith(color: kinlyMuted),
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
}
