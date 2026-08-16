import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/core/access/feature_access_policy.dart';
import 'package:soccer_chat/core/session/app_session.dart';
import 'package:soccer_chat/features/auth/domain/models/app_user.dart';

void main() {
  test('guest can browse and read chat but cannot perform writes', () {
    const session = AppSession.guest();

    expect(
      FeatureAccessPolicy.allows(session, FeaturePermission.browseMatches),
      isTrue,
    );
    expect(
      FeatureAccessPolicy.allows(session, FeaturePermission.readChat),
      isTrue,
    );
    for (final permission in FeaturePermission.values.where(
      (value) =>
          value != FeaturePermission.browseMatches &&
          value != FeaturePermission.readChat,
    )) {
      expect(FeatureAccessPolicy.allows(session, permission), isFalse);
    }
  });

  test('authenticated free user receives interactive permissions', () {
    const user = AppUser(
      id: 'user-id',
      username: 'user_name',
      displayName: 'User',
      subscriptionTier: SubscriptionTier.free,
    );
    const session = AppSession.authenticated(user);

    expect(FeatureAccessPolicy.levelFor(session), UserAccessLevel.free);
    expect(
      FeatureAccessPolicy.allows(session, FeaturePermission.sendMessage),
      isTrue,
    );
    expect(
      FeatureAccessPolicy.allows(
        session,
        FeaturePermission.manageNotifications,
      ),
      isTrue,
    );
  });
}
