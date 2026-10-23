import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/shopping_repository.dart';
import '../domain/shopping_item.dart';

import '../../../core/supabase_client.dart';
import '../../monetization/presentation/monetization_providers.dart';

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => ShoppingRepository(supabase, ref),
);

final shoppingItemsStreamProvider = StreamProvider<List<ShoppingItem>>((ref) {
  final useLocally = ref.watch(useLocallyProvider);
  if (useLocally) {
    return ref.watch(shoppingRepositoryProvider).watchItems('');
  }

  final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
  final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

  if (isPremium) {
    if (membership == null) return const Stream.empty();
    return ref.watch(shoppingRepositoryProvider).watchItems(membership.familyId);
  } else {
    return ref.watch(shoppingRepositoryProvider).watchItems('');
  }
});

final unpurchasedShoppingItemsProvider = Provider<List<ShoppingItem>>((ref) {
  final items = ref.watch(shoppingItemsStreamProvider).valueOrNull ?? [];
  return items.where((i) => !i.isPurchased).toList();
});
