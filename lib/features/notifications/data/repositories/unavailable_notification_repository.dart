import '../../../../core/errors/app_exception.dart';
import '../../domain/models/notification_preference.dart';
import '../../domain/repositories/notification_repository.dart';

class UnavailableNotificationRepository implements NotificationRepository {
  static const _error = AppException(
    'Bildirimler için Supabase bağlantısı yapılandırılmalı.',
  );

  @override
  Future<NotificationPreference> getPreference(String matchId) =>
      Future.error(_error);

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
  }) => Future.error(_error);

  @override
  Future<NotificationPreference> savePreference(
    NotificationPreference preference,
  ) => Future.error(_error);

  @override
  Future<void> unregisterDevice(String token) async {}
}
