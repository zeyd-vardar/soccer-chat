import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/notifications/domain/models/notification_preference.dart';

void main() {
  test('updates one match notification type without changing others', () {
    const initial = NotificationPreference(matchId: '12345');
    final updated = initial
        .setEnabled(MatchNotificationType.goal, true)
        .setEnabled(MatchNotificationType.fulltime, true);

    expect(updated.goalEnabled, isTrue);
    expect(updated.fulltimeEnabled, isTrue);
    expect(updated.yellowCardEnabled, isFalse);
    expect(updated.anyEnabled, isTrue);
  });
}
