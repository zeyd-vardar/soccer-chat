import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

abstract final class AppConfig {
  static const int freeChatCooldownSeconds = 30;
  static const int premiumChatCooldownSeconds = 5;
  static const String demoMatchId = '9900001';
  static String? _value(String key) =>
      dotenv.isInitialized ? dotenv.maybeGet(key) : null;

  static int get liveMatchPollingSeconds =>
      int.tryParse(_value('LIVE_MATCH_POLLING_SECONDS') ?? '') ?? 30;

  static String get supabaseUrl => _value('SUPABASE_URL') ?? '';
  static String get supabaseAnonKey => _value('SUPABASE_ANON_KEY') ?? '';
  static int get footballApiSeason =>
      int.tryParse(_value('FOOTBALL_API_SEASON') ?? '') ??
      (DateTime.now().month >= 7
          ? DateTime.now().year
          : DateTime.now().year - 1);
  static bool get useMockFootballData =>
      (_value('FOOTBALL_USE_MOCK') ?? 'true').toLowerCase() == 'true';
  static String get authRedirectUrl =>
      _value('AUTH_REDIRECT_URL') ??
      'com.soccerchat.soccerChat://login-callback/';

  static List<String> get supabaseConfigurationErrors {
    final errors = <String>[];
    final url = Uri.tryParse(supabaseUrl);
    if (supabaseUrl.isEmpty) {
      errors.add('SUPABASE_URL eksik.');
    } else if (url == null ||
        !url.hasScheme ||
        !url.hasAuthority ||
        (url.scheme != 'https' && url.scheme != 'http')) {
      errors.add('SUPABASE_URL geçerli bir HTTP(S) adresi değil.');
    }
    if (supabaseAnonKey.isEmpty) {
      errors.add('SUPABASE_ANON_KEY eksik.');
    }
    return List.unmodifiable(errors);
  }

  static bool get isSupabaseConfigured => supabaseConfigurationErrors.isEmpty;

  static bool get firebaseEnabled =>
      (_value('FIREBASE_ENABLED') ?? 'false').toLowerCase() == 'true';

  static bool get guestModeEnabled =>
      (_value('GUEST_MODE_ENABLED') ?? 'true').toLowerCase() == 'true';
  static bool get persistGuestSession =>
      (_value('PERSIST_GUEST_SESSION') ?? 'true').toLowerCase() == 'true';
  static bool get sampleDataEnabled =>
      (_value('SAMPLE_DATA_ENABLED') ?? _value('DEMO_MODE') ?? 'true')
          .toLowerCase() ==
      'true';
  static bool get realFootballApiEnabled =>
      (_value('REAL_FOOTBALL_API_ENABLED') ?? 'false').toLowerCase() == 'true';
  static bool get pushNotificationsEnabled =>
      firebaseEnabled &&
      (_value('PUSH_NOTIFICATIONS_ENABLED') ?? 'true').toLowerCase() == 'true';
  static bool get googleAuthEnabled =>
      (_value('GOOGLE_AUTH_ENABLED') ?? 'false').toLowerCase() == 'true';
  static bool get appleAuthEnabled =>
      (_value('APPLE_AUTH_ENABLED') ?? 'false').toLowerCase() == 'true';
  static bool get phoneAuthEnabled =>
      (_value('PHONE_AUTH_ENABLED') ?? 'false').toLowerCase() == 'true';

  static bool get demoMode => !kReleaseMode && sampleDataEnabled;

  static Duration get demoMatchTickDuration => Duration(
    milliseconds:
        int.tryParse(_value('DEMO_MATCH_TICK_MILLISECONDS') ?? '') ?? 3000,
  );

  static Duration get homeSearchDebounceDuration => Duration(
    milliseconds:
        int.tryParse(_value('HOME_SEARCH_DEBOUNCE_MILLISECONDS') ?? '') ?? 300,
  );
}
