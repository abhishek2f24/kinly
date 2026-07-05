// Smoke test placeholder.
//
// The full app requires a live Supabase session (Supabase.initialize) before
// any widget can mount, so a meaningful widget test suite belongs behind a
// test-specific Supabase bootstrap that is out of scope for this MVP. This
// test simply verifies the app's theme builds without throwing.

import 'package:flutter_test/flutter_test.dart';

import 'package:kinly/core/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('appTheme is configured with Material 3', () {
    expect(appTheme.useMaterial3, isTrue);
  });
}
