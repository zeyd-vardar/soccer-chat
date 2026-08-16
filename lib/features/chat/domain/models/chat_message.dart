import 'package:equatable/equatable.dart';

class ChatMessage extends Equatable {
  const ChatMessage({
    required this.id,
    required this.matchId,
    required this.userId,
    required this.username,
    required this.content,
    required this.createdAt,
    this.avatarUrl,
  });

  final String id;
  final String matchId;
  final String userId;
  final String username;
  final String? avatarUrl;
  final String content;
  final DateTime createdAt;

  @override
  List<Object?> get props => [
    id,
    matchId,
    userId,
    username,
    avatarUrl,
    content,
    createdAt,
  ];
}
