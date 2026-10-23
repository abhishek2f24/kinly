import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/bills_repository.dart';
import '../domain/bill.dart';

import '../../../core/supabase_client.dart';
import '../../monetization/presentation/monetization_providers.dart';

final billsRepositoryProvider = Provider<BillsRepository>(
  (ref) => BillsRepository(supabase, ref),
);

final billsStreamProvider = StreamProvider<List<Bill>>((ref) {
  final useLocally = ref.watch(useLocallyProvider);
  if (useLocally) {
    return ref.watch(billsRepositoryProvider).watchBills('');
  }

  final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
  final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

  if (isPremium) {
    if (membership == null) return const Stream.empty();
    return ref.watch(billsRepositoryProvider).watchBills(membership.familyId);
  } else {
    return ref.watch(billsRepositoryProvider).watchBills('');
  }
});

final billPaymentHistoryProvider = StreamProvider<List<BillPayment>>((ref) {
  final useLocally = ref.watch(useLocallyProvider);
  if (useLocally) {
    return ref.watch(billsRepositoryProvider).watchPaymentHistory('');
  }

  final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
  final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

  if (isPremium) {
    if (membership == null) return const Stream.empty();
    return ref
        .watch(billsRepositoryProvider)
        .watchPaymentHistory(membership.familyId);
  } else {
    return ref.watch(billsRepositoryProvider).watchPaymentHistory('');
  }
});

/// The 1-2 soonest upcoming bills by due date, across all bills visible to
/// the current user. Used by the dashboard teaser card.
final soonBillsProvider = Provider<List<Bill>>((ref) {
  final bills = ref.watch(billsStreamProvider).valueOrNull ?? [];
  if (bills.isEmpty) return const [];

  final sorted = [...bills]..sort((a, b) => a.dueDate.compareTo(b.dueDate));
  return sorted.take(2).toList();
});
