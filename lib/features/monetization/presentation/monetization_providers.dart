import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../family/presentation/family_providers.dart';
import '../data/subscription_repository.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) => subscriptionRepository,
);

/// Whether the current user should see ads. Defaults to `false` (i.e. show
/// ads) whenever the user isn't signed in or the entitlement check fails --
/// this is an ads-suppression check, not a paywall gate, so it must never
/// block the UI or crash the app.
final isAdFreeProvider = FutureProvider<bool>((ref) async {
  final userId = ref.watch(currentUserProvider)?.id;
  if (userId == null) return false;

  try {
    final membership = await ref
        .watch(myMembershipProvider.future)
        .timeout(const Duration(seconds: 2));
    final familyId = membership?.familyId;

    return await ref
        .watch(subscriptionRepositoryProvider)
        .isAdFree(userId: userId, familyId: familyId)
        .timeout(const Duration(seconds: 2));
  } catch (_) {
    return false;
  }
});

final isPremiumProvider = isAdFreeProvider;

