import '../session/app_session.dart';

enum UserAccessLevel { guest, free, premium }

enum FeaturePermission {
  browseMatches,
  readChat,
  sendMessage,
  selectTeam,
  manageNotifications,
  createPoll,
  vote,
  editProfile,
  reactToMessage,
  followUser,
}

abstract final class FeatureAccessPolicy {
  static UserAccessLevel levelFor(AppSession session) {
    if (!session.isAuthenticated) return UserAccessLevel.guest;
    return session.user!.subscriptionTier.name == 'premium'
        ? UserAccessLevel.premium
        : UserAccessLevel.free;
  }

  static bool allows(AppSession session, FeaturePermission permission) {
    if (permission == FeaturePermission.browseMatches ||
        permission == FeaturePermission.readChat) {
      return session.type != AppSessionType.unauthenticated;
    }
    return session.isAuthenticated;
  }
}
