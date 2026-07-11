enum MemberRole { admin, adult, child }

MemberRole memberRoleFromString(String value) {
  return MemberRole.values.firstWhere(
    (r) => r.name == value,
    orElse: () => MemberRole.adult,
  );
}

class Family {
  const Family({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String inviteCode;
  final DateTime createdAt;

  factory Family.fromMap(Map<String, dynamic> map) {
    return Family(
      id: map['id'] as String,
      name: map['name'] as String,
      inviteCode: map['invite_code'] as String,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}

class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.familyId,
    required this.userId,
    required this.displayName,
    required this.role,
    this.color = '#C2694B',
    this.avatarUrl,
  });

  final String id;
  final String familyId;
  final String userId;
  final String displayName;
  final MemberRole role;

  /// Hex color (e.g. "#009688") used to color-code this member on the calendar.
  final String color;

  /// Public URL of the member's uploaded profile photo, or null if they
  /// haven't set one (in which case UI falls back to an initials avatar).
  final String? avatarUrl;

  factory FamilyMember.fromMap(Map<String, dynamic> map) {
    return FamilyMember(
      id: map['id'] as String,
      familyId: map['family_id'] as String,
      userId: map['user_id'] as String,
      displayName: map['display_name'] as String,
      role: memberRoleFromString(map['role'] as String),
      color: map['color'] as String? ?? '#C2694B',
      avatarUrl: map['avatar_url'] as String?,
    );
  }

  FamilyMember copyWith({
    String? id,
    String? familyId,
    String? userId,
    String? displayName,
    MemberRole? role,
    String? color,
    String? avatarUrl,
  }) {
    return FamilyMember(
      id: id ?? this.id,
      familyId: familyId ?? this.familyId,
      userId: userId ?? this.userId,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      color: color ?? this.color,
      avatarUrl: avatarUrl ?? this.avatarUrl,
    );
  }
}
