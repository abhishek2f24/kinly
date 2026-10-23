import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/activity/presentation/activity_providers.dart';
import '../features/bills/presentation/bills_providers.dart';
import '../features/calendar/presentation/calendar_providers.dart';
import '../features/chat/presentation/chat_providers.dart';
import '../features/documents/presentation/documents_providers.dart';
import '../features/expenses/presentation/expenses_providers.dart';
import '../features/family/presentation/family_providers.dart';
import '../features/moments/presentation/moments_providers.dart';
import '../features/photos/presentation/photos_providers.dart';
import '../features/shopping/presentation/shopping_providers.dart';
import '../features/tasks/presentation/tasks_providers.dart';
import '../features/whiteboard/presentation/whiteboard_providers.dart';
import '../features/auth/presentation/auth_providers.dart';
import 'supabase_client.dart';

/// How long the realtime socket must be reported as disconnected before the
/// "Reconnecting..." banner is shown. Avoids flashing the banner for brief,
/// harmless blips (e.g. a momentary network handoff).
const _disconnectedBannerDelay = Duration(seconds: 4);

/// How often we poll [RealtimeClient.isConnected] while checking whether to
/// show the disconnected banner. The realtime_client package (2.10.0, as
/// installed) exposes `isConnected`/`connectionState` as simple getters with
/// no broadcast stream, so polling is the simplest reliable way to observe
/// state changes without depending on internal callback wiring.
const _connectionPollInterval = Duration(seconds: 2);

/// Wraps [child] with:
///  1. An [AppLifecycleState.resumed] listener that forces Supabase's
///     realtime websocket to reconnect and invalidates every feature's
///     realtime stream provider, so subscriptions are fresh after the app has
///     been backgrounded long enough for the socket to go stale (a known
///     failure mode on Android, where the OS can suspend network sockets
///     while the app is backgrounded).
///  2. A small non-blocking "Reconnecting..." banner shown only once the
///     realtime socket has been observed disconnected for
///     [_disconnectedBannerDelay].
///
/// Insert this once, near the root of the widget tree (see `KinlyApp` in
/// `lib/main.dart`), so it stays alive for the whole app lifetime.
class RealtimeLifecycle extends ConsumerStatefulWidget {
  const RealtimeLifecycle({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<RealtimeLifecycle> createState() => _RealtimeLifecycleState();
}

class _RealtimeLifecycleState extends ConsumerState<RealtimeLifecycle>
    with WidgetsBindingObserver {
  Timer? _pollTimer;
  Timer? _bannerDelayTimer;
  bool _showBanner = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _startPolling();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    _bannerDelayTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _forceReconnect();
    }
  }

  /// Forces the realtime websocket to reconnect (in case it went stale while
  /// backgrounded) and invalidates every feature's stream provider so they
  /// resubscribe fresh against the reconnected socket rather than silently
  /// hanging off a dead channel.
  void _forceReconnect() {
    unawaited(_reconnectRealtimeClient());

    // Belt-and-suspenders: also invalidate every feature's stream provider
    // so they resubscribe fresh against the reconnected socket, in case a
    // channel was left in a stuck state that a bare reconnect doesn't clear.
    ref.invalidate(calendarEventsStreamProvider);
    ref.invalidate(tasksStreamProvider);
    ref.invalidate(shoppingItemsStreamProvider);
    ref.invalidate(expensesStreamProvider);
    ref.invalidate(recentActivityStreamProvider);
    ref.invalidate(fullActivityStreamProvider);
    ref.invalidate(familyMembersProvider);
    ref.invalidate(whiteboardStrokesStreamProvider);
    ref.invalidate(momentsStreamProvider);
    ref.invalidate(billsStreamProvider);
    ref.invalidate(photosStreamProvider);
    ref.invalidate(documentsStreamProvider);
    ref.invalidate(chatMessagesStreamProvider);
  }

  /// Forces a clean websocket by tearing down the (possibly stale) connection
  /// and reopening it. `disconnect()`/`connect()` are the documented public
  /// API on `RealtimeClient` (realtime_client 2.10.0, as installed) for this;
  /// the client automatically rejoins existing channel subscriptions once
  /// the socket reopens, so `.stream()` providers keep working without
  /// needing to be recreated.
  Future<void> _reconnectRealtimeClient() async {
    try {
      final realtime = supabase.realtime;
      await realtime.disconnect();
      // ignore: invalid_use_of_internal_member
      await realtime.connect();
    } catch (e) {
      // Defensive: never let a realtime API surface change crash resume.
      debugPrint('Realtime reconnect on resume failed: $e');
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(_connectionPollInterval, (_) {
      // Never show the banner when the user has chosen to use the app locally
      // (guest mode) — there is no cloud connection in that mode by design.
      final useLocally = ref.read(useLocallyProvider);
      if (useLocally) {
        _bannerDelayTimer?.cancel();
        _bannerDelayTimer = null;
        if (_showBanner && mounted) setState(() => _showBanner = false);
        return;
      }
      final connected = _isRealtimeConnected();
      if (connected) {
        _bannerDelayTimer?.cancel();
        _bannerDelayTimer = null;
        if (_showBanner && mounted) setState(() => _showBanner = false);
        return;
      }
      // Disconnected: start (if not already running) a delay timer before
      // showing the banner, so brief blips don't flash it.
      _bannerDelayTimer ??= Timer(_disconnectedBannerDelay, () {
        if (mounted && !_isRealtimeConnected()) {
          setState(() => _showBanner = true);
        }
      });
    });
  }

  bool _isRealtimeConnected() {
    try {
      return supabase.realtime.isConnected;
    } catch (_) {
      // If the installed package's API shape ever changes underneath us,
      // fail "connected" so we never show a false-positive banner.
      return true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (_showBanner)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Material(
                color: Colors.transparent,
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Reconnecting…',
                        style: TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
