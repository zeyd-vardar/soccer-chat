import 'dart:async';
import 'dart:io';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../../core/routing/notification_navigation.dart';

enum PushPermissionResult { granted, denied, notDetermined }

class FirebasePushService {
  FirebasePushService({
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
  }) : _messaging = messaging ?? FirebaseMessaging.instance,
       _localNotifications =
           localNotifications ?? FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationChannel(
    'soccer_chat_events',
    'Maç bildirimleri',
    description: 'Gol, kart ve maç durumu bildirimleri',
    importance: Importance.high,
  );

  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _localNotifications;
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  bool _initialized = false;

  Stream<String> get tokenRefreshes => _messaging.onTokenRefresh;

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final matchId = response.payload;
        if (matchId != null && matchId.isNotEmpty) {
          NotificationNavigation.openMatch(matchId);
        }
      },
    );
    final launchDetails = await _localNotifications
        .getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if (launchDetails?.didNotificationLaunchApp == true &&
        launchPayload != null &&
        launchPayload.isNotEmpty) {
      NotificationNavigation.openMatch(launchPayload);
    }
    await _localNotifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      _handleForegroundMessage,
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      _handleOpenedMessage,
    );
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) _handleOpenedMessage(initialMessage);
  }

  Future<PushPermissionResult> requestPermission() async {
    final settings = await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized ||
      AuthorizationStatus.provisional => PushPermissionResult.granted,
      AuthorizationStatus.denied => PushPermissionResult.denied,
      AuthorizationStatus.notDetermined => PushPermissionResult.notDetermined,
    };
  }

  Future<PushPermissionResult> permissionStatus() async {
    final settings = await _messaging.getNotificationSettings();
    return switch (settings.authorizationStatus) {
      AuthorizationStatus.authorized ||
      AuthorizationStatus.provisional => PushPermissionResult.granted,
      AuthorizationStatus.denied => PushPermissionResult.denied,
      AuthorizationStatus.notDetermined => PushPermissionResult.notDetermined,
    };
  }

  Future<String?> getToken() async {
    if (Platform.isIOS) {
      final apnsToken = await _messaging.getAPNSToken();
      if (apnsToken == null) return null;
    }
    return _messaging.getToken();
  }

  Future<void> deleteToken() => _messaging.deleteToken();

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    if (!Platform.isAndroid) return;
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      id: (message.messageId?.hashCode ?? DateTime.now().millisecondsSinceEpoch)
          .abs()
          .remainder(2147483647),
      title: notification.title,
      body: notification.body,
      payload: message.data['match_id'],
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'soccer_chat_events',
          'Maç bildirimleri',
          channelDescription: 'Gol, kart ve maç durumu bildirimleri',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }

  void _handleOpenedMessage(RemoteMessage message) {
    final matchId = message.data['match_id'];
    if (matchId != null && matchId.isNotEmpty) {
      NotificationNavigation.openMatch(matchId);
    }
  }

  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
  }
}
