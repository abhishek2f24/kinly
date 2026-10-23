import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _kPrefsKey = 'whiteboard_dashboard_widget_enabled';

/// Whether the user has allowed the Whiteboard preview card to appear on
/// their Dashboard. `null` means they haven't been asked yet.
final whiteboardWidgetPreferenceProvider = FutureProvider<bool?>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  if (!prefs.containsKey(_kPrefsKey)) return null;
  return prefs.getBool(_kPrefsKey);
});

Future<void> setWhiteboardWidgetEnabled(WidgetRef ref, bool enabled) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool(_kPrefsKey, enabled);
  ref.invalidate(whiteboardWidgetPreferenceProvider);
}
