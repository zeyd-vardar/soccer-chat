import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/app_config.dart';

class GuestSessionController extends ChangeNotifier {
  GuestSessionController({bool initialValue = false}) : _isGuest = initialValue;

  static const storageKey = 'soccer_chat_guest_session';
  bool _isGuest;

  bool get isGuest => _isGuest;

  Future<void> continueAsGuest() async {
    if (!AppConfig.guestModeEnabled) return;
    _isGuest = true;
    notifyListeners();
    if (AppConfig.persistGuestSession) {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(storageKey, true);
    }
  }

  Future<void> clear() async {
    if (_isGuest) {
      _isGuest = false;
      notifyListeners();
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(storageKey);
  }
}
