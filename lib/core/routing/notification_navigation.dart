import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'app_routes.dart';

abstract final class NotificationNavigation {
  static final navigatorKey = GlobalKey<NavigatorState>();
  static String? _pendingMatchId;
  static bool _isAuthenticated = false;

  static void openMatch(String matchId) {
    _pendingMatchId = matchId;
    flushPending();
  }

  static void flushPending() {
    if (!_isAuthenticated) return;
    final context = navigatorKey.currentContext;
    final matchId = _pendingMatchId;
    if (context == null || matchId == null) return;
    _pendingMatchId = null;
    context.goNamed(
      AppRoute.matchRoom.name,
      pathParameters: {'matchId': matchId},
    );
  }

  static void setAuthenticated(bool value) {
    _isAuthenticated = value;
    if (value) flushPending();
  }
}
