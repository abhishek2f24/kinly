import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/supabase_client.dart';
import '../domain/family_photo.dart';

class PhotosRepository {
  PhotosRepository(this._client);

  final SupabaseClient _client;

  Stream<List<FamilyPhoto>> watchPhotos(String familyId) {
    return _client
        .from('photos')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map(
          (rows) =>
              rows.map(FamilyPhoto.fromMap).toList().reversed.toList(),
        );
  }

  /// Uploads [file] to the `family-photos` bucket under
  /// `{familyId}/{uuid}.jpg` and inserts a corresponding `photos` row.
  Future<void> uploadPhoto({
    required String familyId,
    required String uploaderId,
    required XFile file,
    String? caption,
  }) async {
    final id = const Uuid().v4();
    final path = '$familyId/$id.jpg';
    await _client.storage
        .from('family-photos')
        .upload(
          path,
          File(file.path),
          fileOptions: const FileOptions(upsert: true),
        );

    final photo = FamilyPhoto(
      id: id,
      familyId: familyId,
      uploaderId: uploaderId,
      storagePath: path,
      caption: caption,
      createdAt: DateTime.now(),
    );
    await _client.from('photos').insert(photo.toInsertMap(familyId: familyId));
  }

  /// Returns the public URL for a stored photo path.
  String publicUrlFor(String storagePath) {
    return _client.storage.from('family-photos').getPublicUrl(storagePath);
  }

  Future<void> deletePhoto(FamilyPhoto photo) async {
    await _client.storage.from('family-photos').remove([photo.storagePath]);
    await _client.from('photos').delete().eq('id', photo.id);
  }
}

final photosRepository = PhotosRepository(supabase);
