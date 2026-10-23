import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/expenses_repository.dart';
import '../domain/expense.dart';

import '../../../core/supabase_client.dart';
import '../../monetization/presentation/monetization_providers.dart';

final expensesRepositoryProvider = Provider<ExpensesRepository>(
  (ref) => ExpensesRepository(supabase, ref),
);

final expensesStreamProvider = StreamProvider<List<Expense>>((ref) {
  final useLocally = ref.watch(useLocallyProvider);
  if (useLocally) {
    return ref.watch(expensesRepositoryProvider).watchExpenses('');
  }

  final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
  final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

  if (isPremium) {
    if (membership == null) return const Stream.empty();
    return ref.watch(expensesRepositoryProvider).watchExpenses(membership.familyId);
  } else {
    return ref.watch(expensesRepositoryProvider).watchExpenses('');
  }
});

/// Pure function computing net balance per member: amount they've paid on
/// behalf of the family minus their total share of all expenses. Positive
/// means the family pool owes them; negative means they owe the family pool.
/// Extracted so it's unit-testable without a ProviderContainer or Supabase.
Map<String, double> computeMemberBalances(List<Expense> expenses) {
  final balances = <String, double>{};
  for (final expense in expenses) {
    balances.update(
      expense.paidBy,
      (v) => v + expense.amount,
      ifAbsent: () => expense.amount,
    );
    for (final entry in expense.shares.entries) {
      balances.update(
        entry.key,
        (v) => v - entry.value,
        ifAbsent: () => -entry.value,
      );
    }
  }
  return balances;
}

/// Net balance per member: amount they've paid on behalf of the family minus
/// their total share of all expenses. Positive means the family pool owes
/// them; negative means they owe the family pool.
final memberBalancesProvider = Provider<Map<String, double>>((ref) {
  final expenses = ref.watch(expensesStreamProvider).valueOrNull ?? [];
  return computeMemberBalances(expenses);
});

/// A single suggested payment to settle balances: [fromMemberId] (a debtor)
/// pays [toMemberId] (a creditor) [amount].
class Settlement {
  const Settlement({
    required this.fromMemberId,
    required this.toMemberId,
    required this.amount,
  });

  final String fromMemberId;
  final String toMemberId;
  final double amount;
}

/// Classic greedy debt-simplification: repeatedly matches the largest debtor
/// with the largest creditor until all balances are settled (within
/// [epsilon]). Pure function, unit-testable.
List<Settlement> computeSettlements(
  Map<String, double> balances, {
  double epsilon = 0.01,
}) {
  // Work on a mutable copy, dropping anyone already settled.
  final remaining = <String, double>{
    for (final entry in balances.entries)
      if (entry.value.abs() > epsilon) entry.key: entry.value,
  };

  final settlements = <Settlement>[];

  while (true) {
    String? creditorId;
    String? debtorId;
    for (final entry in remaining.entries) {
      if (entry.value > epsilon &&
          (creditorId == null || entry.value > remaining[creditorId]!)) {
        creditorId = entry.key;
      }
      if (entry.value < -epsilon &&
          (debtorId == null || entry.value < remaining[debtorId]!)) {
        debtorId = entry.key;
      }
    }
    if (creditorId == null || debtorId == null) break;

    final creditorAmount = remaining[creditorId]!;
    final debtorAmount = -remaining[debtorId]!;
    final settled = creditorAmount < debtorAmount
        ? creditorAmount
        : debtorAmount;

    settlements.add(
      Settlement(
        fromMemberId: debtorId,
        toMemberId: creditorId,
        amount: settled,
      ),
    );

    remaining[creditorId] = creditorAmount - settled;
    remaining[debtorId] = -(debtorAmount - settled);

    if (remaining[creditorId]!.abs() <= epsilon) remaining.remove(creditorId);
    if (remaining[debtorId]!.abs() <= epsilon) remaining.remove(debtorId);
  }

  return settlements;
}
