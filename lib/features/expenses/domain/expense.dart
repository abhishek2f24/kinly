enum SplitType { equal, custom }

SplitType splitTypeFromString(String value) {
  return SplitType.values.firstWhere(
    (s) => s.name == value,
    orElse: () => SplitType.equal,
  );
}

class Expense {
  const Expense({
    required this.id,
    required this.familyId,
    required this.description,
    required this.amount,
    required this.paidBy,
    required this.splitType,
    required this.shares,
    required this.createdAt,
    this.createdBy,
  });

  final String id;
  final String familyId;
  final String description;
  final double amount;
  final String paidBy;
  final SplitType splitType;

  /// Member id -> amount owed by that member for this expense. Always sums
  /// to [amount], regardless of split type.
  final Map<String, double> shares;

  final DateTime createdAt;

  /// Family-member id of whoever logged this expense, or null for rows
  /// created before this field existed (treated as deletable by anyone).
  final String? createdBy;

  factory Expense.fromMap(Map<String, dynamic> map) {
    final rawShares = (map['shares'] as Map).cast<String, dynamic>();
    return Expense(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      description: map['description'] as String,
      amount: (map['amount'] as num).toDouble(),
      paidBy: map['paid_by'] as String,
      splitType: splitTypeFromString(map['split_type'] as String),
      shares: rawShares.map((k, v) => MapEntry(k, (v as num).toDouble())),
      createdAt: DateTime.parse(map['created_at'] as String),
      createdBy: map['created_by'] as String?,
    );
  }

  Map<String, dynamic> toInsertMap() {
    return {
      'family_id': familyId,
      'description': description,
      'amount': amount,
      'paid_by': paidBy,
      'split_type': splitType.name,
      'shares': shares,
      'created_by': createdBy,
    };
  }
}
