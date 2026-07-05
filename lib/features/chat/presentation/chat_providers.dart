import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../family/presentation/family_providers.dart';
import '../data/chat_repository.dart';
import '../domain/chat_message.dart';

final chatRepositoryProvider = Provider<ChatRepository>(
  (ref) => chatRepository,
);

final chatMessagesStreamProvider = StreamProvider<List<ChatMessage>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(chatRepositoryProvider).watchMessages(membership.familyId);
});

/// Key prefix for the locally-stored "last read" timestamp, one per family.
String _lastReadPrefsKey(String familyId) => 'chat_last_read_at_$familyId';

/// The last time the current user opened the chat screen for their family,
/// read from local device storage. This is the simplest possible v1 unread
/// indicator: no `message_reads` table, just a per-device timestamp compared
/// against the newest message's `created_at`.
final chatLastReadAtProvider = FutureProvider<DateTime?>((ref) async {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return null;

  final prefs = await SharedPreferences.getInstance();
  final stored = prefs.getString(_lastReadPrefsKey(membership.familyId));
  return stored == null ? null : DateTime.parse(stored);
});

/// Whether there's at least one chat message newer than the last time the
/// user opened the chat screen. Drives the unread dot on the "Chat" row.
final hasUnreadMessagesProvider = Provider<bool>((ref) {
  final messages = ref.watch(chatMessagesStreamProvider).valueOrNull;
  if (messages == null || messages.isEmpty) return false;

  final lastReadAt = ref.watch(chatLastReadAtProvider).valueOrNull;
  if (lastReadAt == null) return true;

  return messages.last.createdAt.isAfter(lastReadAt);
});

/// Marks the family's chat as read as of now, persisted locally per-device.
/// Call this when the user opens the chat screen.
Future<void> markChatRead(WidgetRef ref, String familyId) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    _lastReadPrefsKey(familyId),
    DateTime.now().toIso8601String(),
  );
  ref.invalidate(chatLastReadAtProvider);
}
