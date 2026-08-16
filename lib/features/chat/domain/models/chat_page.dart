import 'chat_message.dart';

class ChatPage {
  const ChatPage({required this.messages, required this.hasMore});

  final List<ChatMessage> messages;
  final bool hasMore;
}
