import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/local_storage_service.dart';
import '../../monetization/presentation/monetization_providers.dart';
import '../domain/whiteboard_stroke.dart';

class WhiteboardRepository {
  WhiteboardRepository(this._client, this._ref);

  final SupabaseClient _client;
  final Ref _ref;

  bool get _useCloud {
    final hasSession = _client.auth.currentUser != null;
    final isPremium = _ref.read(isPremiumProvider).valueOrNull ?? false;
    return hasSession && isPremium;
  }

  Stream<List<WhiteboardStroke>> watchWhiteboard(String familyId) {
    if (_useCloud) {
      return _client
          .from('whiteboards')
          .stream(primaryKey: ['family_id'])
          .eq('family_id', familyId)
          .map((rows) {
            if (rows.isEmpty) return const <WhiteboardStroke>[];
            final strokes = (rows.first['strokes'] as List? ?? [])
                .cast<Map<String, dynamic>>();
            return strokes.map(WhiteboardStroke.fromMap).toList();
          });
    } else {
      return LocalStorageService.instance.watch('whiteboards').map((rows) {
        if (rows.isEmpty) return const <WhiteboardStroke>[];
        final strokes = (rows.first['strokes'] as List? ?? [])
            .cast<Map<String, dynamic>>();
        return strokes.map(WhiteboardStroke.fromMap).toList();
      });
    }
  }

  Future<void> saveStrokes(
    String familyId,
    List<WhiteboardStroke> strokes, {
    required String updatedBy,
    DateTime? expiresAt,
  }) async {
    if (_useCloud) {
      await _client.from('whiteboards').upsert({
        'family_id': familyId,
        'strokes': strokes.map((s) => s.toMap()).toList(),
        'updated_by': updatedBy,
        'updated_at': DateTime.now().toIso8601String(),
        'expires_at': expiresAt?.toIso8601String(),
      });
    } else {
      // Local storage whiteboard is just a single entry in whiteboards list
      final row = {
        'id': 'local_board',
        'family_id': familyId,
        'strokes': strokes.map((s) => s.toMap()).toList(),
        'updated_by': updatedBy,
        'updated_at': DateTime.now().toIso8601String(),
        'expires_at': expiresAt?.toIso8601String(),
      };
      await LocalStorageService.instance.saveItems('whiteboards', [row]);
    }
  }
}
