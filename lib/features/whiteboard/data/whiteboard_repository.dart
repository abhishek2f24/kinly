import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase_client.dart';
import '../domain/whiteboard_stroke.dart';

class WhiteboardRepository {
  WhiteboardRepository(this._client);

  final SupabaseClient _client;

  Stream<List<WhiteboardStroke>> watchWhiteboard(String familyId) {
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
  }

  Future<void> saveStrokes(
    String familyId,
    List<WhiteboardStroke> strokes, {
    required String updatedBy,
    DateTime? expiresAt,
  }) async {
    await _client.from('whiteboards').upsert({
      'family_id': familyId,
      'strokes': strokes.map((s) => s.toMap()).toList(),
      'updated_by': updatedBy,
      'updated_at': DateTime.now().toIso8601String(),
      'expires_at': expiresAt?.toIso8601String(),
    });
  }
}

final whiteboardRepository = WhiteboardRepository(supabase);
