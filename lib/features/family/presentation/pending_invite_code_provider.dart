import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds an invite code the user arrived with via a `kinly://join?code=`
/// deep link, before they've necessarily signed in/up. The join form reads
/// this on init to pre-fill the code field. Intentionally in-memory only
/// (not persisted across app kills) — simple pass for now.
final pendingInviteCodeProvider = StateProvider<String?>((ref) => null);
