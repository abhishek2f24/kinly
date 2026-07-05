import 'package:flutter_test/flutter_test.dart';

import 'package:kinly/features/expenses/domain/expense.dart';
import 'package:kinly/features/expenses/presentation/expenses_providers.dart';

Expense _expense({
  required String paidBy,
  required double amount,
  required Map<String, double> shares,
}) {
  return Expense(
    id: 'e-$paidBy-$amount',
    familyId: 'family-1',
    description: 'test expense',
    amount: amount,
    paidBy: paidBy,
    splitType: SplitType.equal,
    shares: shares,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  group('computeMemberBalances', () {
    test('returns empty map for no expenses', () {
      expect(computeMemberBalances([]), isEmpty);
    });

    test('single expense split equally between payer and one other', () {
      final expenses = [
        _expense(
          paidBy: 'alice',
          amount: 100,
          shares: {'alice': 50, 'bob': 50},
        ),
      ];
      final balances = computeMemberBalances(expenses);
      expect(balances['alice'], closeTo(50, 0.001)); // paid 100, owes 50 -> +50
      expect(balances['bob'], closeTo(-50, 0.001)); // owes 50, paid 0 -> -50
    });

    test('multiple expenses accumulate across members', () {
      final expenses = [
        _expense(
          paidBy: 'alice',
          amount: 90,
          shares: {'alice': 30, 'bob': 30, 'carol': 30},
        ),
        _expense(
          paidBy: 'bob',
          amount: 60,
          shares: {'alice': 20, 'bob': 20, 'carol': 20},
        ),
      ];
      final balances = computeMemberBalances(expenses);
      // alice: paid 90, owes 30+20=50 -> +40
      expect(balances['alice'], closeTo(40, 0.001));
      // bob: paid 60, owes 30+20=50 -> +10
      expect(balances['bob'], closeTo(10, 0.001));
      // carol: paid 0, owes 30+20=50 -> -50
      expect(balances['carol'], closeTo(-50, 0.001));
    });
  });

  group('computeSettlements', () {
    test('no settlements needed when balances are empty', () {
      expect(computeSettlements({}), isEmpty);
    });

    test('two-member simple debt produces one settlement', () {
      final settlements = computeSettlements({'alice': 50.0, 'bob': -50.0});
      expect(settlements, hasLength(1));
      expect(settlements.first.fromMemberId, 'bob');
      expect(settlements.first.toMemberId, 'alice');
      expect(settlements.first.amount, closeTo(50, 0.001));
    });

    test('three-member case settles all balances to zero', () {
      final balances = {'alice': 40.0, 'bob': 10.0, 'carol': -50.0};
      final settlements = computeSettlements(balances);

      final net = <String, double>{};
      for (final s in settlements) {
        net.update(
          s.fromMemberId,
          (v) => v - s.amount,
          ifAbsent: () => -s.amount,
        );
        net.update(s.toMemberId, (v) => v + s.amount, ifAbsent: () => s.amount);
      }
      for (final entry in balances.entries) {
        expect(net[entry.key] ?? 0, closeTo(entry.value, 0.001));
      }
      // Greedy debt simplification should never need more than n-1 payments.
      expect(settlements.length, lessThanOrEqualTo(balances.length - 1));
    });

    test('balances within epsilon are treated as settled', () {
      final settlements = computeSettlements({'alice': 0.001, 'bob': -0.001});
      expect(settlements, isEmpty);
    });
  });
}
