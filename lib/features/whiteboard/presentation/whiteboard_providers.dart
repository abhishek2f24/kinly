import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/whiteboard_repository.dart';
import '../domain/whiteboard_stroke.dart';

import '../../../core/supabase_client.dart';
import '../../monetization/presentation/monetization_providers.dart';

final whiteboardRepositoryProvider = Provider<WhiteboardRepository>(
  (ref) => WhiteboardRepository(supabase, ref),
);

final whiteboardStrokesStreamProvider =
    StreamProvider<List<WhiteboardStroke>>((ref) {
      final useLocally = ref.watch(useLocallyProvider);
      if (useLocally) {
        return ref.watch(whiteboardRepositoryProvider).watchWhiteboard('');
      }

      final isPremium = ref.watch(isPremiumProvider.select((v) => v.valueOrNull)) ?? false;
      final membership = ref.watch(myMembershipProvider.select((v) => v.valueOrNull));

      if (isPremium) {
        if (membership == null) return const Stream.empty();
        return ref
            .watch(whiteboardRepositoryProvider)
            .watchWhiteboard(membership.familyId);
      } else {
        return ref
            .watch(whiteboardRepositoryProvider)
            .watchWhiteboard('');
      }
    });
