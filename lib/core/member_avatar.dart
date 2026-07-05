import 'package:flutter/material.dart';

import '../features/family/domain/family_member.dart';
import '../features/family/domain/member_color.dart';

/// Shared avatar widget for a family member: shows their uploaded profile
/// photo if set, otherwise falls back to a colored circle with initials.
class MemberAvatar extends StatelessWidget {
  const MemberAvatar({super.key, required this.member, this.radius = 16});

  final FamilyMember member;
  final double radius;

  @override
  Widget build(BuildContext context) {
    if (member.avatarUrl != null && member.avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: colorFromHex(member.color),
        backgroundImage: NetworkImage(member.avatarUrl!),
      );
    }
    final initials = member.displayName.isEmpty
        ? '?'
        : member.displayName[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: colorFromHex(member.color),
      child: Text(
        initials,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.8,
        ),
      ),
    );
  }
}
