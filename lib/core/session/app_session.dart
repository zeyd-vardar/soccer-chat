import '../../features/auth/domain/models/app_user.dart';

enum AppSessionType { unauthenticated, guest, authenticated }

class AppSession {
  const AppSession._(this.type, [this.user]);

  const AppSession.unauthenticated() : this._(AppSessionType.unauthenticated);
  const AppSession.guest() : this._(AppSessionType.guest);
  const AppSession.authenticated(AppUser user)
    : this._(AppSessionType.authenticated, user);

  final AppSessionType type;
  final AppUser? user;

  bool get isGuest => type == AppSessionType.guest;
  bool get isAuthenticated => type == AppSessionType.authenticated;
}
