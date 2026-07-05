import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/shopping_repository.dart';
import '../domain/shopping_item.dart';

final shoppingRepositoryProvider = Provider<ShoppingRepository>(
  (ref) => shoppingRepository,
);

final shoppingItemsStreamProvider = StreamProvider<List<ShoppingItem>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(shoppingRepositoryProvider).watchItems(membership.familyId);
});

final unpurchasedShoppingItemsProvider = Provider<List<ShoppingItem>>((ref) {
  final items = ref.watch(shoppingItemsStreamProvider).valueOrNull ?? [];
  return items.where((i) => !i.isPurchased).toList();
});
