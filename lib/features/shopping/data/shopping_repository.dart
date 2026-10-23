import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/shopping_item.dart';

class ShoppingRepository {
  ShoppingRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<ShoppingItem>> watchItems(String familyId) {
    if (_useCloud) {
      return _client
          .from('shopping_items')
          .stream(primaryKey: ['id'])
          .eq('family_id', familyId)
          .order('created_at')
          .map((rows) => rows.map(ShoppingItem.fromMap).toList());
    } else {
      return LocalStorageService.instance.watch('shopping_items').map(
            (rows) => rows.map(ShoppingItem.fromMap).toList(),
          );
    }
  }

  Future<void> createItem(ShoppingItem item) async {
    if (_useCloud) {
      await _client
          .from('shopping_items')
          .insert(item.toInsertMap(familyId: item.familyId));
    } else {
      await LocalStorageService.instance.insert('shopping_items', {
        'id': item.id,
        'family_id': item.familyId,
        'name': item.name,
        'category': item.category.name,
        'quantity': item.quantity,
        'price_estimate': item.priceEstimate,
        'purchased_by': item.purchasedBy,
        'is_purchased': item.isPurchased,
        'created_at': item.createdAt.toIso8601String(),
        'created_by': item.createdBy,
      });
    }
  }

  Future<void> updateItem(String id, Map<String, dynamic> changes) async {
    if (_useCloud) {
      await _client.from('shopping_items').update(changes).eq('id', id);
    } else {
      await LocalStorageService.instance.update('shopping_items', id, changes);
    }
  }

  Future<void> setPurchased(
    String id,
    bool isPurchased, {
    String? purchasedBy,
  }) async {
    await updateItem(id, {
      'is_purchased': isPurchased,
      'purchased_by': isPurchased ? purchasedBy : null,
    });
  }

  Future<void> deleteItem(String id) async {
    if (_useCloud) {
      await _client.from('shopping_items').delete().eq('id', id);
    } else {
      await LocalStorageService.instance.delete('shopping_items', id);
    }
  }
}
