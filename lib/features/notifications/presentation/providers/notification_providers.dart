import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../data/repositories/supabase_notification_repository.dart';
import '../../data/repositories/unavailable_notification_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../services/firebase_push_service.dart';
import '../../services/notification_coordinator.dart';
import '../controllers/notification_preference_controller.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  if (!AppConfig.isSupabaseConfigured) {
    return UnavailableNotificationRepository();
  }
  return SupabaseNotificationRepository(Supabase.instance.client);
});

final firebasePushServiceProvider = Provider<FirebasePushService?>((ref) {
  if (!AppConfig.firebaseEnabled || Firebase.apps.isEmpty) return null;
  return FirebasePushService();
});

final notificationCoordinatorProvider = Provider<NotificationCoordinator>((
  ref,
) {
  final coordinator = NotificationCoordinator(
    ref.watch(firebasePushServiceProvider),
    ref.watch(notificationRepositoryProvider),
  );
  ref.onDispose(coordinator.dispose);
  return coordinator;
});

final notificationPreferenceControllerProvider = ChangeNotifierProvider
    .autoDispose
    .family<NotificationPreferenceController, String>((ref, matchId) {
      final controller = NotificationPreferenceController(
        matchId,
        ref.watch(notificationRepositoryProvider),
        ref.watch(notificationCoordinatorProvider),
      );
      controller.initialize();
      return controller;
    });
