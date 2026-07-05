import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../supabase_client.dart';
import 'fcm_service.dart';

final fcmServiceProvider = Provider<FcmService>((ref) => FcmService(supabase));

/// Registers the device's FCM token as soon as a user is signed in. Read
/// once near the app root (see [KinlyApp]) so the listener is created
/// exactly once for the app's lifetime; `FcmService.initialize()` itself is
/// idempotent, so re-reads are harmless.
final fcmRegistrationProvider = Provider<void>((ref) {
  ref.listen(currentUserProvider, (previous, next) {
    if (previous == null && next != null) {
      ref.read(fcmServiceProvider).initialize();
    }
  }, fireImmediately: true);
});
