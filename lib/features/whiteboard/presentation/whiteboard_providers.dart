import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/whiteboard_repository.dart';
import '../domain/whiteboard_stroke.dart';

final whiteboardRepositoryProvider = Provider<WhiteboardRepository>(
  (ref) => whiteboardRepository,
);

final whiteboardStrokesStreamProvider =
    StreamProvider<List<WhiteboardStroke>>((ref) {
      final membership = ref.watch(myMembershipProvider).valueOrNull;
      if (membership == null) return const Stream.empty();
      return ref
          .watch(whiteboardRepositoryProvider)
          .watchWhiteboard(membership.familyId);
    });
