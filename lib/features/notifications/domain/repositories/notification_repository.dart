import '../models/notification_preference.dart';

abstract interface class NotificationRepository {
  Future<NotificationPreference> getPreference(String matchId);
  Future<NotificationPreference> savePreference(
    NotificationPreference preference,
  );
  Future<void> registerDevice({
    required String token,
    required String platform,
  });
  Future<void> unregisterDevice(String token);
}
