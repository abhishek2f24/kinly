enum ShoppingCategory { vegetables, dairy, snacks, household, other }

ShoppingCategory shoppingCategoryFromString(String value) {
  return ShoppingCategory.values.firstWhere(
    (c) => c.name == value,
    orElse: () => ShoppingCategory.other,
  );
}

class ShoppingItem {
  const ShoppingItem({
    required this.id,
    required this.familyId,
    required this.name,
    required this.category,
    required this.quantity,
    this.priceEstimate,
    this.purchasedBy,
    required this.isPurchased,
    required this.createdAt,
    this.createdBy,
  });

  final String id;
  final String familyId;
  final String name;
  final ShoppingCategory category;
  final int quantity;
  final double? priceEstimate;
  final String? purchasedBy;
  final bool isPurchased;
  final DateTime createdAt;

  /// Family-member id of whoever added this item, or null for rows
  /// created before this field existed (treated as deletable by anyone).
  final String? createdBy;

  factory ShoppingItem.fromMap(Map<String, dynamic> map) {
    return ShoppingItem(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      name: map['name'] as String,
      category: shoppingCategoryFromString(map['category'] as String),
      quantity: map['quantity'] as int,
      priceEstimate: (map['price_estimate'] as num?)?.toDouble(),
      purchasedBy: map['purchased_by'] as String?,
      isPurchased: map['is_purchased'] as bool,
      createdAt: DateTime.parse(map['created_at'] as String),
      createdBy: map['created_by'] as String?,
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'name': name,
      'category': category.name,
      'quantity': quantity,
      'price_estimate': priceEstimate,
      'purchased_by': purchasedBy,
      'is_purchased': isPurchased,
      'created_by': createdBy,
    };
  }
}
