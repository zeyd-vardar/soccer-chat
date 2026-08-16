import '../models/chat_message.dart';
import '../models/chat_page.dart';
import '../models/chat_realtime_event.dart';

abstract interface class ChatRepository {
  Future<ChatPage> getMessages({
    required String matchId,
    ChatMessage? before,
    int limit = 50,
  });
  Stream<ChatRealtimeEvent> watchMatchMessages(String matchId);
  Future<ChatMessage> sendMessage({
    required String matchId,
    required String content,
  });
}
