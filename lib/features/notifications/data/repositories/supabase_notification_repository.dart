import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/models/notification_preference.dart';
import '../../domain/repositories/notification_repository.dart';

class SupabaseNotificationRepository implements NotificationRepository {
  const SupabaseNotificationRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<NotificationPreference> getPreference(String matchId) async {
    try {
      final rows = await _client
          .from('notification_preferences')
          .select()
          .eq('match_id', matchId)
          .limit(1);
      if (rows.isEmpty) return NotificationPreference(matchId: matchId);
      return _fromJson(rows.first);
    } on Object catch (error) {
      throw AppException('Bildirim tercihleri yüklenemedi.', cause: error);
    }
  }

  @override
  Future<NotificationPreference> savePreference(
    NotificationPreference preference,
  ) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AppException('Bildirimleri açmak için giriş yapmalısınız.');
    }
    try {
      final row = await _client
          .from('notification_preferences')
          .upsert({
            'user_id': userId,
            'match_id': preference.matchId,
            'goal_enabled': preference.goalEnabled,
            'yellow_card_enabled': preference.yellowCardEnabled,
            'red_card_enabled': preference.redCardEnabled,
            'substitution_enabled': preference.substitutionEnabled,
            'match_start_enabled': preference.matchStartEnabled,
            'halftime_enabled': preference.halftimeEnabled,
            'fulltime_enabled': preference.fulltimeEnabled,
          }, onConflict: 'user_id,match_id')
          .select()
          .single();
      return _fromJson(row);
    } on Object catch (error) {
      throw AppException('Bildirim tercihleri kaydedilemedi.', cause: error);
    }
  }

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
  }) async {
    try {
      await _client.rpc(
        'register_device_token',
        params: {'p_fcm_token': token, 'p_platform': platform},
      );
    } on Object catch (error) {
      throw AppException('Cihaz bildirim kaydı tamamlanamadı.', cause: error);
    }
  }

  @override
  Future<void> unregisterDevice(String token) async {
    try {
      await _client.from('user_devices').delete().eq('fcm_token', token);
    } on Object catch (error) {
      throw AppException('Cihaz bildirim kaydı kaldırılamadı.', cause: error);
    }
  }

  NotificationPreference _fromJson(Map<String, dynamic> json) =>
      NotificationPreference(
        id: json['id'] as String,
        matchId: json['match_id'].toString(),
        goalEnabled: json['goal_enabled'] as bool? ?? false,
        yellowCardEnabled: json['yellow_card_enabled'] as bool? ?? false,
        redCardEnabled: json['red_card_enabled'] as bool? ?? false,
        substitutionEnabled: json['substitution_enabled'] as bool? ?? false,
        matchStartEnabled: json['match_start_enabled'] as bool? ?? false,
        halftimeEnabled: json['halftime_enabled'] as bool? ?? false,
        fulltimeEnabled: json['fulltime_enabled'] as bool? ?? false,
      );
}
