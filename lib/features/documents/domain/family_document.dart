enum DocumentTheme { house, holidays, medical, bills, other }

DocumentTheme documentThemeFromString(String value) {
  return DocumentTheme.values.firstWhere(
    (t) => t.name == value,
    orElse: () => DocumentTheme.other,
  );
}

enum DocumentVisibility { private, family }

DocumentVisibility documentVisibilityFromString(String value) {
  return DocumentVisibility.values.firstWhere(
    (v) => v.name == value,
    orElse: () => DocumentVisibility.family,
  );
}

class FamilyDocument {
  const FamilyDocument({
    required this.id,
    required this.familyId,
    required this.uploaderId,
    required this.storagePath,
    required this.fileName,
    this.fileType,
    required this.theme,
    required this.visibility,
    this.fileSizeBytes = 0,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String uploaderId;
  final String storagePath;
  final String fileName;
  final String? fileType;
  final DocumentTheme theme;
  final DocumentVisibility visibility;
  final int fileSizeBytes;
  final DateTime createdAt;

  factory FamilyDocument.fromMap(Map<String, dynamic> map) {
    return FamilyDocument(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      uploaderId: map['uploader_id'] as String,
      storagePath: map['storage_path'] as String,
      fileName: map['file_name'] as String,
      fileType: map['file_type'] as String?,
      theme: documentThemeFromString(map['theme'] as String),
      visibility: documentVisibilityFromString(map['visibility'] as String),
      fileSizeBytes: (map['file_size_bytes'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'uploader_id': uploaderId,
      'storage_path': storagePath,
      'file_name': fileName,
      'file_type': fileType,
      'theme': theme.name,
      'visibility': visibility.name,
      'file_size_bytes': fileSizeBytes,
    };
  }
}
