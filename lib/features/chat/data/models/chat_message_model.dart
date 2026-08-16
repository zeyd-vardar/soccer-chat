import '../../domain/models/chat_message.dart';

class ChatMessageModel {
  const ChatMessageModel({
    required this.id,
    required this.matchId,
    required this.userId,
    required this.content,
    required this.createdAt,
    required this.username,
    this.avatarUrl,
  });

  factory ChatMessageModel.fromJson(
    Map<String, dynamic> json, {
    Map<String, dynamic>? profile,
  }) {
    final joinedProfile = json['profiles'] as Map<String, dynamic>?;
    final resolvedProfile = joinedProfile ?? profile ?? const {};
    return ChatMessageModel(
      id: json['id'] as String,
      matchId: json['match_id'].toString(),
      userId: json['user_id'] as String,
      content: json['content'] as String? ?? '',
      createdAt:
          DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now().toUtc(),
      username: resolvedProfile['username'] as String? ?? 'kullanici',
      avatarUrl: resolvedProfile['avatar_url'] as String?,
    );
  }

  final String id;
  final String matchId;
  final String userId;
  final String username;
  final String? avatarUrl;
  final String content;
  final DateTime createdAt;

  ChatMessage toDomain() => ChatMessage(
    id: id,
    matchId: matchId,
    userId: userId,
    username: username,
    avatarUrl: avatarUrl,
    content: content,
    createdAt: createdAt,
  );
}
