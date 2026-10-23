class FamilyPhoto {
  const FamilyPhoto({
    required this.id,
    required this.familyId,
    required this.uploaderId,
    required this.storagePath,
    this.caption,
    this.fileSizeBytes = 0,
    required this.createdAt,
  });

  final String id;
  final String familyId;
  final String uploaderId;
  final String storagePath;
  final String? caption;
  final int fileSizeBytes;
  final DateTime createdAt;

  factory FamilyPhoto.fromMap(Map<String, dynamic> map) {
    return FamilyPhoto(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      uploaderId: map['uploader_id'] as String,
      storagePath: map['storage_path'] as String,
      caption: map['caption'] as String?,
      fileSizeBytes: (map['file_size_bytes'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toInsertMap({required String familyId}) {
    return {
      'family_id': familyId,
      'uploader_id': uploaderId,
      'storage_path': storagePath,
      'caption': caption,
      'file_size_bytes': fileSizeBytes,
    };
  }
}
