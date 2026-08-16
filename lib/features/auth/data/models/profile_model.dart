import '../../domain/models/app_user.dart';

class ProfileModel {
  const ProfileModel({
    required this.id,
    required this.username,
    required this.displayName,
    required this.subscriptionTier,
    this.avatarUrl,
    this.favoriteTeamId,
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      id: json['id'] as String,
      username: json['username'] as String,
      displayName: json['display_name'] as String? ?? '',
      avatarUrl: json['avatar_url'] as String?,
      favoriteTeamId: json['favorite_team_id'] as String?,
      subscriptionTier: switch (json['subscription_tier']) {
        'premium' => SubscriptionTier.premium,
        _ => SubscriptionTier.free,
      },
    );
  }

  final String id;
  final String username;
  final String displayName;
  final String? avatarUrl;
  final String? favoriteTeamId;
  final SubscriptionTier subscriptionTier;

  AppUser toDomain({String? email, String? phoneNumber}) => AppUser(
    id: id,
    username: username,
    displayName: displayName,
    email: email,
    phoneNumber: phoneNumber,
    avatarUrl: avatarUrl,
    supportedTeamId: favoriteTeamId,
    subscriptionTier: subscriptionTier,
  );
}
