import 'chat_message.dart';

enum ChatRealtimeConnection { connected, disconnected }

class ChatRealtimeEvent {
  const ChatRealtimeEvent.message(this.message) : connection = null;

  const ChatRealtimeEvent.connection(this.connection) : message = null;

  final ChatMessage? message;
  final ChatRealtimeConnection? connection;
}
