import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/event_checklist_repository.dart';
import '../data/event_comments_repository.dart';
import '../domain/event_checklist_item.dart';
import '../domain/event_comment.dart';

final eventCommentsRepositoryProvider = Provider<EventCommentsRepository>(
  (ref) => eventCommentsRepository,
);

final eventCommentsStreamProvider =
    StreamProvider.family<List<EventComment>, String>((ref, eventId) {
      return ref.watch(eventCommentsRepositoryProvider).watchComments(eventId);
    });

final eventChecklistRepositoryProvider = Provider<EventChecklistRepository>(
  (ref) => eventChecklistRepository,
);

final eventChecklistStreamProvider =
    StreamProvider.family<List<EventChecklistItem>, String>((ref, eventId) {
      return ref.watch(eventChecklistRepositoryProvider).watchItems(eventId);
    });
