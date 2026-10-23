import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/activity/presentation/activity_screen.dart';
import '../features/auth/presentation/auth_providers.dart';
import '../features/auth/presentation/check_email_screen.dart';
import '../features/auth/presentation/phone_sign_in_screen.dart';
import '../features/auth/presentation/sign_in_screen.dart';
import '../features/auth/presentation/sign_up_screen.dart';
import '../features/bills/presentation/bills_screen.dart';
import '../features/calendar/presentation/calendar_screen.dart';
import '../features/chat/presentation/chat_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/documents/presentation/documents_screen.dart';
import '../features/expenses/presentation/expenses_screen.dart';
import '../features/help/presentation/help_screen.dart';
import '../features/moments/presentation/moments_screen.dart';
import '../features/family/presentation/family_onboarding_screen.dart';
import '../features/family/presentation/family_providers.dart';
import '../features/family/presentation/family_settings_screen.dart';
import '../features/family/presentation/invite_members_screen.dart';
import '../features/family/presentation/pending_invite_code_provider.dart';
import '../features/family/presentation/profile_edit_screen.dart';
import '../features/more/presentation/more_screen.dart';
import '../features/monetization/presentation/go_ad_free_screen.dart';
import '../features/notifications/presentation/notification_settings_screen.dart';
import '../features/photos/presentation/photos_screen.dart';
import '../features/search/presentation/search_screen.dart';
import '../features/shopping/presentation/shopping_screen.dart';
import '../features/tasks/presentation/tasks_screen.dart';
import '../features/whiteboard/presentation/whiteboard_screen.dart';
import 'app_shell.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier(ref);

  return GoRouter(
    initialLocation: '/',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      // Deep link entry point, e.g. kinly://join?code=ABC123. Stash the
      // code (before the auth check below, so it survives a redirect to
      // sign-in/sign-up for users who aren't logged in yet) for the join
      // form to pick up once the user reaches onboarding.
      if (state.matchedLocation == '/join') {
        final code = state.uri.queryParameters['code'];
        if (code != null && code.isNotEmpty) {
          ref.read(pendingInviteCodeProvider.notifier).state = code;
        }
      }

      final isSignedIn = ref.read(currentUserProvider) != null;
      final useLocally = ref.read(useLocallyProvider);
      final isAuthRoute =
          state.matchedLocation == '/sign-in' ||
          state.matchedLocation == '/sign-in/phone' ||
          state.matchedLocation == '/sign-up';
      final isCheckEmailRoute = state.matchedLocation == '/check-email';

      if (!isSignedIn) {
        if (useLocally) {
          if (isAuthRoute || isCheckEmailRoute || state.matchedLocation == '/family-onboarding') {
            return '/calendar';
          }
          return null;
        }
        return (isAuthRoute || isCheckEmailRoute) ? null : '/sign-in';
      }

      final membershipAsync = ref.read(myMembershipProvider);
      final hasFamily = membershipAsync.valueOrNull != null;
      final isOnboardingRoute = state.matchedLocation == '/family-onboarding';
      final isLoadingMembership = membershipAsync.isLoading;

      if (isAuthRoute || isCheckEmailRoute) return '/calendar';

      if (isLoadingMembership) return null;

      if (!hasFamily && !isOnboardingRoute) return '/family-onboarding';
      if (hasFamily && isOnboardingRoute) return '/calendar';

      return null;
    },
    routes: [
      GoRoute(
        path: '/sign-in',
        builder: (context, state) => const SignInScreen(),
        routes: [
          GoRoute(
            path: 'phone',
            builder: (context, state) => const PhoneSignInScreen(),
          ),
        ],
      ),
      GoRoute(
        path: '/sign-up',
        builder: (context, state) => const SignUpScreen(),
      ),
      GoRoute(
        path: '/check-email',
        builder: (context, state) => CheckEmailScreen(
          email: state.uri.queryParameters['email'] ?? '',
        ),
      ),
      GoRoute(path: '/', redirect: (context, state) => '/calendar'),
      GoRoute(
        path: '/join',
        redirect: (context, state) {
          // Deep link entry point, e.g. kinly://join?code=ABC123. Stash
          // the code for the join form to pick up, then route into the
          // normal onboarding/join flow (which itself redirects to sign-in
          // if the user isn't authenticated yet).
          final code = state.uri.queryParameters['code'];
          if (code != null && code.isNotEmpty) {
            ref.read(pendingInviteCodeProvider.notifier).state = code;
          }
          return '/family-onboarding';
        },
      ),
      GoRoute(
        path: '/family-onboarding',
        builder: (context, state) => const FamilyOnboardingScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const FamilySettingsScreen(),
      ),
      GoRoute(
        path: '/invite-members',
        builder: (context, state) => const InviteMembersScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (context, state) => const ProfileEditScreen(),
      ),
      GoRoute(
        path: '/activity',
        builder: (context, state) => const ActivityScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        path: '/go-ad-free',
        builder: (context, state) => const GoAdFreeScreen(),
      ),
      GoRoute(path: '/tasks', builder: (context, state) => const TasksScreen()),
      GoRoute(
        path: '/search',
        builder: (context, state) => const SearchScreen(),
      ),
      GoRoute(
        path: '/shopping',
        builder: (context, state) => const ShoppingScreen(),
      ),
      GoRoute(
        path: '/expenses',
        builder: (context, state) => const ExpensesScreen(),
      ),
      GoRoute(
        path: '/whiteboard',
        builder: (context, state) => const WhiteboardScreen(),
      ),
      GoRoute(
        path: '/moments',
        builder: (context, state) => const MomentsScreen(),
      ),
      GoRoute(path: '/bills', builder: (context, state) => const BillsScreen()),
      GoRoute(
        path: '/photos',
        builder: (context, state) => const PhotosScreen(),
      ),
      GoRoute(
        path: '/documents',
        builder: (context, state) => const DocumentsScreen(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => const ChatScreen(),
      ),
      GoRoute(
        path: '/help',
        builder: (context, state) => const HelpScreen(),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/calendar',
                builder: (context, state) => const CalendarScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/today',
                builder: (context, state) => const DashboardScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity-tab',
                builder: (context, state) => const ActivityScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/more',
                builder: (context, state) => const MoreScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// Bridges Riverpod state changes into a [Listenable] so go_router re-runs
/// its redirect logic whenever auth or family membership changes.
class _RouterRefreshNotifier extends ChangeNotifier {
  _RouterRefreshNotifier(Ref ref) {
    ref.listen(currentUserProvider, (_, _) => notifyListeners());
    ref.listen(myMembershipProvider, (_, _) => notifyListeners());
  }
}
