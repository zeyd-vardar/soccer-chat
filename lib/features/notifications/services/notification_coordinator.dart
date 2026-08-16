import 'dart:async';
import 'dart:io';

import '../../../core/errors/app_exception.dart';
import '../domain/repositories/notification_repository.dart';
import 'firebase_push_service.dart';

class NotificationCoordinator {
  NotificationCoordinator(this._pushService, this._repository);

  final FirebasePushService? _pushService;
  final NotificationRepository _repository;
  StreamSubscription<String>? _tokenSubscription;
  bool _initialized = false;
  bool _registrationEnabled = false;

  Future<void> initialize() async {
    if (_initialized || _pushService == null) return;
    _initialized = true;
    await _pushService.initialize();
    _tokenSubscription = _pushService.tokenRefreshes.listen(
      (token) => unawaited(_registerTokenSafely(token)),
    );
  }

  Future<void> _registerTokenSafely(String token) async {
    if (!_registrationEnabled) return;
    try {
      await _registerToken(token);
    } on Object {
      // Token refresh will fire again at startup. Preference saves also retry
      // registration, so a transient network failure is non-fatal.
    }
  }

  Future<void> syncExistingPermission() async {
    if (_pushService == null) return;
    _registrationEnabled = true;
    try {
      final status = await _pushService.permissionStatus();
      if (status != PushPermissionResult.granted) return;
      final token = await _pushService.getToken();
      if (token != null) await _registerToken(token);
    } on Object {
      // Startup sync is best effort and retried on token refresh or preference
      // changes. It must never break application startup.
    }
  }

  Future<void> ensurePermissionAndRegister() async {
    if (_pushService == null) {
      throw const AppException(
        'Firebase henüz yapılandırılmamış. Bildirimler şu anda kullanılamıyor.',
      );
    }
    await initialize();
    _registrationEnabled = true;
    final permission = await _pushService.requestPermission();
    if (permission == PushPermissionResult.denied) {
      throw const AppException(
        'Bildirim izni reddedildi. Ayarlar uygulamasından SoccerChat bildirimlerine izin verebilirsiniz.',
      );
    }
    if (permission != PushPermissionResult.granted) {
      throw const AppException('Bildirim izni verilmeden bu özellik açılamaz.');
    }
    final token = await _pushService.getToken();
    if (token == null) {
      throw const AppException(
        'Cihaz bildirim anahtarı henüz hazır değil. Birkaç saniye sonra tekrar deneyin.',
      );
    }
    await _registerToken(token);
  }

  Future<void> _registerToken(String token) => _repository.registerDevice(
    token: token,
    platform: Platform.isIOS ? 'ios' : 'android',
  );

  Future<void> unregisterCurrentDevice() async {
    if (_pushService == null) return;
    _registrationEnabled = false;
    final token = await _pushService.getToken();
    if (token != null) {
      try {
        await _repository.unregisterDevice(token);
      } on Object {
        // Deleting the local FCM token below invalidates delivery even when the
        // database is temporarily unreachable.
      }
    }
    try {
      await _pushService.deleteToken();
    } on Object {
      // Logout must still complete offline. Invalid tokens are pruned by the
      // backend sender if Firebase later rejects them.
    }
  }

  Future<void> handleSignedOut() async {
    _registrationEnabled = false;
    if (_pushService == null) return;
    try {
      await _pushService.deleteToken();
    } on Object {
      // Invalid/stale tokens are pruned when the backend receives an FCM error.
    }
  }

  Future<void> dispose() async {
    await _tokenSubscription?.cancel();
    await _pushService?.dispose();
  }
}
