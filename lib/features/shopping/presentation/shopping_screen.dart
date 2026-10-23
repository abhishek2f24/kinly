import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/premium_widgets.dart';
import '../../../core/theme.dart';
import '../../../core/undo_dismissible.dart';
import '../../activity/domain/activity_entry.dart';
import '../../activity/presentation/activity_providers.dart';
import '../../family/domain/family_member.dart';
import '../../family/presentation/family_providers.dart';
import '../domain/shopping_item.dart';
import 'shopping_form_dialog.dart';
import 'shopping_providers.dart';

class ShoppingScreen extends ConsumerStatefulWidget {
  const ShoppingScreen({super.key});

  @override
  ConsumerState<ShoppingScreen> createState() => _ShoppingScreenState();
}

class _ShoppingScreenState extends ConsumerState<ShoppingScreen> {
  final Set<String> _pendingDeleteIds = {};

  @override
  Widget build(BuildContext context) {
    final itemsAsync = ref.watch(shoppingItemsStreamProvider);
    final membership = ref.watch(myMembershipProvider).valueOrNull;

    return PremiumScaffold(
      appBar: AppBar(title: const Text('Shopping')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showShoppingFormDialog(
          context,
          ref,
          familyId: membership?.familyId ?? '',
        ),
        icon: const Icon(PhosphorIconsBold.plus),
        label: const Text('New Item'),
      ),
      child: itemsAsync.when(
        data: (allItems) {
          final items = allItems
              .where((i) => !_pendingDeleteIds.contains(i.id))
              .toList();
          final groups = <ShoppingCategory, List<ShoppingItem>>{};
          for (final item in items) {
            groups.putIfAbsent(item.category, () => []).add(item);
          }

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 112),
              children: [
                const PremiumPageTitle(
                  title: 'Shared shopping lists',
                  subtitle:
                      'Keep the house stocked without duplicate trips or forgotten basics.',
                ),
                const SizedBox(height: 16),
                if (items.isEmpty)
                  EmptyStatePanel(
                    title: 'No items yet',
                    body:
                        'Start with milk, fruit, diapers, or the one thing everyone forgets.',
                    icon: PhosphorIconsRegular.shoppingBagOpen,
                    action: PremiumActionButton(
                      label: 'Add Item',
                      onPressed: () => showShoppingFormDialog(
                        context,
                        ref,
                        familyId: membership?.familyId ?? '',
                      ),
                    ),
                  )
                else
                  ...groups.entries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4, bottom: 10),
                            child: Text(
                              entry.key.name,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: kinlyGreenDeep),
                            ),
                          ),
                          ...entry.value.map(
                            (item) => Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _ShoppingTile(
                                item: item,
                                onSwipeDelete: () {
                                  setState(
                                    () => _pendingDeleteIds.add(item.id),
                                  );
                                },
                                onConfirmedDelete: () {
                                  ref
                                      .read(shoppingRepositoryProvider)
                                      .deleteItem(item.id);
                                },
                                onUndoDelete: () {
                                  if (mounted) {
                                    setState(
                                      () => _pendingDeleteIds.remove(item.id),
                                    );
                                  }
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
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
              onPressed: () => ref.invalidate(shoppingItemsStreamProvider),
              child: const Text('Retry'),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShoppingTile extends ConsumerWidget {
  const _ShoppingTile({
    required this.item,
    required this.onSwipeDelete,
    required this.onConfirmedDelete,
    required this.onUndoDelete,
  });

  final ShoppingItem item;
  final VoidCallback onSwipeDelete;
  final VoidCallback onConfirmedDelete;
  final VoidCallback onUndoDelete;

  Future<void> _confirmDelete(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete item?'),
        content: Text('"${item.name}" will be removed for everyone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    onSwipeDelete();
    onConfirmedDelete();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myMembership = ref.watch(myMembershipProvider).valueOrNull;
    final currentMemberId = myMembership?.id;
    final canDelete =
        item.createdBy == null ||
        item.createdBy == currentMemberId ||
        myMembership?.role == MemberRole.admin;

    final card = PremiumListCard(
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => showShoppingFormDialog(
            context,
            ref,
            familyId: item.familyId,
            existing: item,
          ),
          onLongPress: canDelete ? () => _confirmDelete(context) : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () async {
                    final isPurchased = !item.isPurchased;
                    await ref
                        .read(shoppingRepositoryProvider)
                        .setPurchased(
                          item.id,
                          isPurchased,
                          purchasedBy: currentMemberId,
                        );
                    if (!isPurchased) return;
                    final myMembership = ref
                        .read(myMembershipProvider)
                        .valueOrNull;
                    if (myMembership == null) return;
                    await ref
                        .read(activityRepositoryProvider)
                        .logActivity(
                          familyId: item.familyId,
                          actorMemberId: myMembership.id,
                          actionType: ActivityActionType.shoppingPurchased,
                          summary:
                              '${myMembership.displayName} bought ${item.name}',
                        );
                  },
                  child: Container(
                    width: 28,
                    height: 28,
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: item.isPurchased ? kinlyGreen : Colors.white,
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: item.isPurchased
                            ? kinlyGreen
                            : kinlyLine,
                        width: 1.4,
                      ),
                    ),
                    child: item.isPurchased
                        ? const Icon(
                            PhosphorIconsBold.check,
                            size: 16,
                            color: Colors.white,
                          )
                        : null,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(
                              decoration: item.isPurchased
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          PremiumIconLabel(
                            icon: PhosphorIconsRegular.stack,
                            label: 'x${item.quantity}',
                          ),
                          PremiumIconLabel(
                            icon: PhosphorIconsRegular.tag,
                            label: item.category.name,
                          ),
                          if (item.priceEstimate != null)
                            PremiumIconLabel(
                              icon: PhosphorIconsRegular.currencyInr,
                              label: item.priceEstimate!.toStringAsFixed(2),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
    );

    if (!canDelete) return card;

    return UndoDismissible(
      dismissibleKey: ValueKey(item.id),
      message: 'Item deleted.',
      onDismissedImmediately: onSwipeDelete,
      onConfirmedDismiss: onConfirmedDelete,
      onUndo: onUndoDelete,
      child: card,
    );
  }
}
