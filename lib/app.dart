import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/routing/app_router.dart';
import 'core/routing/notification_navigation.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/auth/domain/models/app_user.dart';
import 'features/chat/presentation/providers/chat_providers.dart';
import 'features/notifications/presentation/providers/notification_providers.dart';
import 'core/session/session_providers.dart';

class SoccerChatApp extends ConsumerStatefulWidget {
  const SoccerChatApp({super.key});

  @override
  ConsumerState<SoccerChatApp> createState() => _SoccerChatAppState();
}

class _SoccerChatAppState extends ConsumerState<SoccerChatApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(
        ref
            .read(notificationCoordinatorProvider)
            .initialize()
            .catchError((Object _) {}),
      );
      _handleAuthState(ref.read(authStateProvider));
    });
  }

  void _handleAuthState(AsyncValue<AppUser?> state) {
    final user = state.value;
    NotificationNavigation.setAuthenticated(user != null);
    if (user != null) {
      unawaited(ref.read(guestSessionProvider).clear());
      unawaited(
        ref.read(notificationCoordinatorProvider).syncExistingPermission(),
      );
    } else {
      unawaited(ref.read(notificationCoordinatorProvider).handleSignedOut());
      ref.invalidate(chatControllerProvider);
      ref.invalidate(chatRepositoryProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(authStateProvider, (previous, next) {
      _handleAuthState(next);
    });
    return MaterialApp.router(
      title: 'SoccerChat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      routerConfig: ref.watch(appRouterProvider),
    );
  }
}
