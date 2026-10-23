import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => authRepository,
);

final authStateChangesProvider = StreamProvider<AuthState>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

/// Convenience provider for the currently signed-in user, updates as auth
/// state changes.
final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateChangesProvider).valueOrNull;
  return authState?.session?.user ??
      ref.watch(authRepositoryProvider).currentUser;
});

class UseLocallyNotifier extends StateNotifier<bool> {
  UseLocallyNotifier() : super(false) {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool('use_locally') ?? false;
  }

  Future<void> setUseLocally(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('use_locally', value);
    state = value;
  }
}

final useLocallyProvider = StateNotifierProvider<UseLocallyNotifier, bool>((ref) {
  return UseLocallyNotifier();
});

