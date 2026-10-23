import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'core/analytics.dart';
import 'core/local_reminders.dart';
import 'core/notifications/notification_providers.dart';
import 'core/realtime_lifecycle.dart';
import 'core/router.dart';
import 'core/supabase_client.dart';
import 'core/theme.dart';
import 'features/auth/presentation/auth_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    // Falls through without push notifications when google-services.json /
    // GoogleService-Info.plist hasn't been added to the platform projects
    // yet, so local dev without Firebase configured doesn't crash.
    debugPrint('Firebase.initializeApp() failed, continuing without it: $e');
  }
  if (firebaseReady) {
    try {
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    } catch (e) {
      debugPrint('Crashlytics setup failed, continuing without it: $e');
    }
  }
  try {
    await MobileAds.instance.initialize();
  } catch (e) {
    // Ads are non-critical; don't crash the app if the Mobile Ads SDK can't
    // initialize (e.g. missing AdMob App ID meta-data on some platforms).
    debugPrint('MobileAds.instance.initialize() failed, continuing without it: $e');
  }
  try {
    await LocalReminders.instance.initialize();
  } catch (e) {
    // Reminders are non-critical; never block app startup on them.
    debugPrint('LocalReminders.initialize() failed, continuing without it: $e');
  }
  if (supabaseUrl.isEmpty || supabaseAnonKey.isEmpty) {
    runApp(const _MissingConfigApp());
    return;
  }
  await initSupabase();
  runApp(const ProviderScope(child: KinlyApp()));
}

/// Shown instead of crashing when the app is launched without the required
/// --dart-define values for Supabase.
class _MissingConfigApp extends StatelessWidget {
  const _MissingConfigApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kinly: Family Planner & Calendar',
      theme: appTheme,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.settings_suggest,
                  size: 64,
                  color: Colors.teal,
                ),
                const SizedBox(height: 16),
                Text(
                  'Supabase not configured',
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Pass --dart-define=SUPABASE_URL=... and '
                  '--dart-define=SUPABASE_ANON_KEY=... when running the app.',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class KinlyApp extends ConsumerWidget {
  const KinlyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Starts the FCM token registration listener for the app's lifetime;
    // it registers a token as soon as a user signs in (see
    // notification_providers.dart).
    ref.watch(fcmRegistrationProvider);
    ref.listen(currentUserProvider, (_, user) {
      Analytics.setUserId(user?.id);
    });
    return MaterialApp.router(
      title: 'Kinly: Family Planner & Calendar',
      theme: appTheme,
      routerConfig: router,
      builder: (context, child) =>
          RealtimeLifecycle(child: child ?? const SizedBox.shrink()),
    );
  }
}
