import 'package:equatable/equatable.dart';

enum SubscriptionTier { free, premium }

class AppUser extends Equatable {
  const AppUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.subscriptionTier,
    this.email,
    this.phoneNumber,
    this.avatarUrl,
    this.supportedTeamId,
  });

  final String id;
  final String username;
  final String displayName;
  final String? email;
  final String? phoneNumber;
  final String? avatarUrl;
  final String? supportedTeamId;
  final SubscriptionTier subscriptionTier;

  @override
  List<Object?> get props => [
    id,
    username,
    displayName,
    email,
    phoneNumber,
    avatarUrl,
    supportedTeamId,
    subscriptionTier,
  ];
}
