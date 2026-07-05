import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/documents_repository.dart';
import '../domain/family_document.dart';

final documentsRepositoryProvider = Provider<DocumentsRepository>(
  (ref) => documentsRepository,
);

final documentsStreamProvider = StreamProvider<List<FamilyDocument>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref
      .watch(documentsRepositoryProvider)
      .watchDocuments(membership.familyId);
});

/// The currently-selected theme filter for the documents screen, or null
/// for "All".
final selectedDocumentThemeProvider = StateProvider<DocumentTheme?>(
  (ref) => null,
);
