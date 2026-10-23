import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../../../core/supabase_client.dart';
import '../domain/family_document.dart';

class DocumentsRepository {
  DocumentsRepository(this._client);

  final SupabaseClient _client;

  Stream<List<FamilyDocument>> watchDocuments(String familyId) {
    return _client
        .from('documents')
        .stream(primaryKey: ['id'])
        .eq('family_id', familyId)
        .order('created_at')
        .map(
          (rows) =>
              rows.map(FamilyDocument.fromMap).toList().reversed.toList(),
        );
  }

  /// Uploads [file] to the `family-documents` bucket under
  /// `{familyId}/{uuid}_{fileName}` and inserts a corresponding `documents`
  /// row.
  Future<void> uploadDocument({
    required String familyId,
    required String uploaderId,
    required PlatformFile file,
    required DocumentTheme theme,
    required DocumentVisibility visibility,
  }) async {
    final id = const Uuid().v4();
    final path = '$familyId/${id}_${file.name}';
    await _client.storage
        .from('family-documents')
        .upload(
          path,
          File(file.path!),
          fileOptions: const FileOptions(upsert: true),
        );

    final document = FamilyDocument(
      id: id,
      familyId: familyId,
      uploaderId: uploaderId,
      storagePath: path,
      fileName: file.name,
      fileType: file.extension,
      theme: theme,
      visibility: visibility,
      fileSizeBytes: file.size,
      createdAt: DateTime.now(),
    );
    try {
      await _client
          .from('documents')
          .insert(document.toInsertMap(familyId: familyId));
    } catch (e) {
      // The file already uploaded to storage; if the DB insert is rejected
      // (e.g. free-plan quota exceeded), clean it up so it's not orphaned.
      await _client.storage.from('family-documents').remove([path]);
      rethrow;
    }
  }

  /// Returns the public URL for a stored document path.
  String publicUrlFor(String storagePath) {
    return _client.storage.from('family-documents').getPublicUrl(storagePath);
  }

  Future<void> deleteDocument(FamilyDocument document) async {
    await _client.storage.from('family-documents').remove([
      document.storagePath,
    ]);
    await _client.from('documents').delete().eq('id', document.id);
  }
}

final documentsRepository = DocumentsRepository(supabase);
