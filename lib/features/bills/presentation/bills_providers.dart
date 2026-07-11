import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/bills_repository.dart';
import '../domain/bill.dart';

final billsRepositoryProvider = Provider<BillsRepository>(
  (ref) => billsRepository,
);

final billsStreamProvider = StreamProvider<List<Bill>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(billsRepositoryProvider).watchBills(membership.familyId);
});

final billPaymentHistoryProvider = StreamProvider<List<BillPayment>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref
      .watch(billsRepositoryProvider)
      .watchPaymentHistory(membership.familyId);
});

/// The 1-2 soonest upcoming bills by due date, across all bills visible to
/// the current user. Used by the dashboard teaser card.
final soonBillsProvider = Provider<List<Bill>>((ref) {
  final bills = ref.watch(billsStreamProvider).valueOrNull ?? [];
  if (bills.isEmpty) return const [];

  final sorted = [...bills]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return sorted.take(2).toList();
});
