import 'package:flutter/foundation.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/models/notification_preference.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../services/notification_coordinator.dart';

class NotificationPreferenceController extends ChangeNotifier {
  NotificationPreferenceController(
    this._matchId,
    this._repository,
    this._coordinator,
  );

  final String _matchId;
  final NotificationRepository _repository;
  final NotificationCoordinator _coordinator;

  NotificationPreference? preference;
  bool isLoading = true;
  bool isSaving = false;
  String? errorMessage;

  Future<void> initialize() async {
    try {
      preference = await _repository.getPreference(_matchId);
    } on Object catch (error) {
      errorMessage = _message(error);
      preference = NotificationPreference(matchId: _matchId);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setEnabled(MatchNotificationType type, bool enabled) async {
    if (isSaving || preference == null) return;
    isSaving = true;
    errorMessage = null;
    notifyListeners();
    try {
      if (enabled) await _coordinator.ensurePermissionAndRegister();
      preference = await _repository.savePreference(
        preference!.setEnabled(type, enabled),
      );
    } on Object catch (error) {
      errorMessage = _message(error);
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  String _message(Object error) =>
      error is AppException ? error.message : 'Bildirim ayarı değiştirilemedi.';
}
