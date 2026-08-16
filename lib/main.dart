import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/config/configuration_error_app.dart';
import 'core/session/guest_session_controller.dart';
import 'core/session/session_providers.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // A background isolate does not share the Firebase app initialized by the
  // UI isolate. Initializing here keeps future data-only messages safe too.
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp();
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await dotenv.load(isOptional: true);
  final configurationErrors = AppConfig.supabaseConfigurationErrors;
  final canBrowseLocally = AppConfig.sampleDataEnabled;
  var persistedGuest = false;
  if (AppConfig.guestModeEnabled && AppConfig.persistGuestSession) {
    final preferences = await SharedPreferences.getInstance();
    persistedGuest =
        preferences.getBool(GuestSessionController.storageKey) ?? false;
  }
  String? startupError;
  if (configurationErrors.isEmpty) {
    try {
      await Supabase.initialize(
        url: AppConfig.supabaseUrl,
        publishableKey: AppConfig.supabaseAnonKey,
      );
    } on Object {
      startupError = 'Supabase bağlantısı başlatılamadı.';
    }
  }
  if (configurationErrors.isEmpty &&
      startupError == null &&
      AppConfig.firebaseEnabled) {
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } on Object {
      // Native Firebase configuration is project-specific. Keep the rest of
      // the app usable until FlutterFire configuration has been supplied.
    }
  }
  final errors = canBrowseLocally
      ? <String>[]
      : [...configurationErrors, ?startupError];
  runApp(
    ProviderScope(
      overrides: [
        guestSessionProvider.overrideWith(
          (ref) => GuestSessionController(initialValue: persistedGuest),
        ),
      ],
      child: errors.isEmpty
          ? const SoccerChatApp()
          : ConfigurationErrorApp(errors: errors),
    ),
  );
}
