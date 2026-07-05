import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../family/presentation/family_providers.dart';
import '../data/photos_repository.dart';
import '../domain/family_photo.dart';

final photosRepositoryProvider = Provider<PhotosRepository>(
  (ref) => photosRepository,
);

final photosStreamProvider = StreamProvider<List<FamilyPhoto>>((ref) {
  final membership = ref.watch(myMembershipProvider).valueOrNull;
  if (membership == null) return const Stream.empty();
  return ref.watch(photosRepositoryProvider).watchPhotos(membership.familyId);
});
