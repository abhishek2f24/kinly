import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/calendar_event.dart';
import 'event_editor_screen.dart';

Future<void> showEventFormDialog(
  BuildContext context,
  WidgetRef ref, {
  required String familyId,
  required DateTime initialDate,
  CalendarEvent? existing,
}) {
  return openEventEditor(
    context,
    ref,
    familyId: familyId,
    initialDate: initialDate,
    existing: existing,
  );
}
