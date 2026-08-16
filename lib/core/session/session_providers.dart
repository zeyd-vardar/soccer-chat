import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../features/auth/presentation/providers/auth_providers.dart';
import 'app_session.dart';
import 'guest_session_controller.dart';

final guestSessionProvider = ChangeNotifierProvider<GuestSessionController>(
  (ref) => GuestSessionController(),
);

final appSessionProvider = Provider<AppSession>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user != null) return AppSession.authenticated(user);
  if (ref.watch(guestSessionProvider).isGuest) return const AppSession.guest();
  return const AppSession.unauthenticated();
});
