import '../../../../core/errors/app_exception.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_page.dart';
import '../../domain/models/chat_realtime_event.dart';
import '../../domain/repositories/chat_repository.dart';

class UnavailableChatRepository implements ChatRepository {
  static const _error = AppException(
    'Canlı sohbet için Supabase bağlantısı yapılandırılmalı.',
  );

  @override
  Future<ChatPage> getMessages({
    required String matchId,
    ChatMessage? before,
    int limit = 50,
  }) => Future.error(_error);

  @override
  Future<ChatMessage> sendMessage({
    required String matchId,
    required String content,
  }) => Future.error(_error);

  @override
  Stream<ChatRealtimeEvent> watchMatchMessages(String matchId) =>
      Stream<ChatRealtimeEvent>.error(_error);
}
