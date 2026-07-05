import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/shopping_item.dart';

class ShoppingRepository {
  ShoppingRepository(this._client);

  final SupabaseClient _client;

  Stream<List<ShoppingItem>> watchItems(String familyId) {
    return _client
        .from('shopping_items')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map((rows) => rows.map(ShoppingItem.fromMap).toList());
  }

  Future<void> createItem(ShoppingItem item) async {
    await _client
        .from('shopping_items')
        .insert(item.toInsertMap(familyId: item.familyId));
  }

  Future<void> updateItem(String id, Map<String, dynamic> changes) async {
    await _client.from('shopping_items').update(changes).eq('id', id);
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
    await _client.from('shopping_items').delete().eq('id', id);
  }
}

final shoppingRepository = ShoppingRepository(supabase);
