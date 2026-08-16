import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/domain/models/app_user.dart';
import '../../features/auth/presentation/screens/phone_auth_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/splash_screen.dart';
import '../../features/auth/presentation/providers/auth_providers.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/league_detail_screen.dart';
import '../../features/home/presentation/screens/my_team_screen.dart';
import '../../features/match_room/presentation/screens/match_room_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/demo/presentation/screens/demo_match_room_screen.dart';
import '../session/app_session.dart';
import '../session/session_providers.dart';
import 'app_routes.dart';
import 'notification_navigation.dart';

final authRouterRefreshProvider = Provider<AuthRouterRefresh>((ref) {
  final refresh = AuthRouterRefresh(
    ref.read(authStateProvider),
    ref.read(guestSessionProvider).isGuest,
  );
  ref.listen(authStateProvider, (previous, next) => refresh.update(next));
  ref.listen(
    guestSessionProvider.select((session) => session.isGuest),
    (previous, next) => refresh.updateGuest(next),
  );
  ref.onDispose(refresh.dispose);
  return refresh;
});

final appRouterProvider = Provider<GoRouter>((ref) {
  // Watching the property also rebuilds the router when the local guest
  // session changes; the refresh listener handles changes after construction.
  final isGuest = ref.watch(guestSessionProvider).isGuest;
  final authRefresh = ref.watch(authRouterRefreshProvider);
  authRefresh.isGuest = isGuest;
  return GoRouter(
    navigatorKey: NotificationNavigation.navigatorKey,
    refreshListenable: authRefresh,
    initialLocation: '/',
    redirect: (context, state) {
      final authState = authRefresh.authState;
      if (authState.isLoading && !authRefresh.isGuest) {
        return state.matchedLocation == '/' ? null : '/';
      }
      final user = authState.value;
      final isAuthRoute =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register' ||
          state.matchedLocation == '/phone-auth';
      final sessionType = user != null
          ? AppSessionType.authenticated
          : authRefresh.isGuest
          ? AppSessionType.guest
          : AppSessionType.unauthenticated;
      if (sessionType == AppSessionType.unauthenticated) {
        return isAuthRoute ? null : '/login';
      }
      if (sessionType == AppSessionType.guest) {
        if (state.matchedLocation == '/') return '/home';
        return null;
      }
      if (isAuthRoute || state.matchedLocation == '/') return '/home';
      return null;
    },
    routes: [
      GoRoute(
        path: '/',
        name: AppRoute.splash.name,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: '/matches/sample/:matchId',
        name: AppRoute.sampleMatch.name,
        builder: (context, state) =>
            DemoMatchRoomScreen(matchId: state.pathParameters['matchId']!),
      ),
      GoRoute(
        path: '/login',
        name: AppRoute.login.name,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        name: AppRoute.register.name,
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/phone-auth',
        name: AppRoute.phoneAuth.name,
        builder: (context, state) => const PhoneAuthScreen(),
      ),
      GoRoute(
        path: '/home',
        name: AppRoute.home.name,
        builder: (context, state) => const HomeScreen(),
      ),
      GoRoute(
        path: '/league/:leagueId',
        name: AppRoute.leagueDetail.name,
        builder: (context, state) =>
            LeagueDetailScreen(leagueId: state.pathParameters['leagueId']!),
      ),
      GoRoute(
        path: '/matches/:matchId',
        name: AppRoute.matchRoom.name,
        builder: (context, state) =>
            MatchRoomScreen(matchId: state.pathParameters['matchId']!),
      ),
      GoRoute(
        path: '/profile',
        name: AppRoute.profile.name,
        builder: (context, state) => const ProfileScreen(),
      ),
      GoRoute(
        path: '/my-team',
        name: AppRoute.myTeam.name,
        builder: (context, state) => const MyTeamScreen(),
      ),
    ],
  );
});

class AuthRouterRefresh extends ChangeNotifier {
  AuthRouterRefresh(this.authState, this.isGuest);

  AsyncValue<AppUser?> authState;
  bool isGuest;

  void update(AsyncValue<AppUser?> value) {
    final wasAuthenticated = authState.value != null;
    final isAuthenticated = value.value != null;
    final loadingChanged = authState.isLoading != value.isLoading;
    authState = value;
    if (wasAuthenticated != isAuthenticated || loadingChanged) {
      notifyListeners();
    }
  }

  void updateGuest(bool value) {
    if (isGuest == value) return;
    isGuest = value;
    notifyListeners();
  }
}
