import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/auth/domain/models/app_user.dart';
import 'package:soccer_chat/features/chat/domain/chat_cooldown_exception.dart';
import 'package:soccer_chat/features/chat/domain/models/chat_message.dart';
import 'package:soccer_chat/features/chat/domain/models/chat_page.dart';
import 'package:soccer_chat/features/chat/domain/models/chat_realtime_event.dart';
import 'package:soccer_chat/features/chat/domain/repositories/chat_repository.dart';
import 'package:soccer_chat/features/chat/presentation/controllers/chat_controller.dart';

void main() {
  const user = AppUser(
    id: 'user-a',
    username: 'user_a',
    displayName: 'User A',
    subscriptionTier: SubscriptionTier.free,
  );

  test('deduplicates the same message from fetch, send and realtime', () async {
    final repository = _FakeChatRepository(initialMessages: [_message]);
    final controller = ChatController('123', repository, user);
    await controller.initialize();

    repository.sentMessage = _message;
    expect(await controller.send(' Merhaba '), isTrue);
    repository.emit(ChatRealtimeEvent.message(_message));
    await Future<void>.delayed(Duration.zero);

    expect(controller.messages, hasLength(1));
    expect(repository.lastSentContent, 'Merhaba');
    controller.dispose();
    await repository.dispose();
  });

  test('syncs missed messages after realtime reconnect', () async {
    final repository = _FakeChatRepository(initialMessages: [_message]);
    final controller = ChatController('123', repository, user);
    await controller.initialize();
    repository.latestMessages = [_message, _secondMessage];

    repository.emit(
      const ChatRealtimeEvent.connection(ChatRealtimeConnection.disconnected),
    );
    repository.emit(
      const ChatRealtimeEvent.connection(ChatRealtimeConnection.connected),
    );
    await Future<void>.delayed(const Duration(milliseconds: 10));

    expect(controller.messages.map((item) => item.id), [
      'message-1',
      'message-2',
    ]);
    expect(controller.isConnected, isTrue);
    controller.dispose();
    await repository.dispose();
  });

  test('uses the remaining cooldown returned by the server', () async {
    final repository = _FakeChatRepository(initialMessages: const [])
      ..sendError = const ChatCooldownException(27);
    final controller = ChatController('123', repository, user);
    await controller.initialize();

    expect(await controller.send('Merhaba'), isFalse);
    expect(controller.cooldownRemaining, inInclusiveRange(26, 27));
    expect(controller.errorMessage, contains('27 saniye'));
    controller.dispose();
    await repository.dispose();
  });

  test('keeps a bounded in-memory message window', () async {
    final messages = List.generate(
      550,
      (index) => ChatMessage(
        id: 'message-${index.toString().padLeft(3, '0')}',
        matchId: '123',
        userId: 'user-a',
        username: 'user_a',
        content: 'Mesaj $index',
        createdAt: DateTime.utc(2026, 8, 15).add(Duration(seconds: index)),
      ),
    );
    final repository = _FakeChatRepository(initialMessages: messages);
    final controller = ChatController('123', repository, user);
    await controller.initialize();

    expect(controller.messages, hasLength(ChatController.maxMessagesInMemory));
    expect(controller.messages.first.id, 'message-050');
    expect(controller.hasMore, isFalse);
    controller.dispose();
    await repository.dispose();
  });
}

final _message = ChatMessage(
  id: 'message-1',
  matchId: '123',
  userId: 'user-a',
  username: 'user_a',
  content: 'Merhaba',
  createdAt: DateTime.utc(2026, 8, 15, 12),
);

final _secondMessage = ChatMessage(
  id: 'message-2',
  matchId: '123',
  userId: 'user-b',
  username: 'user_b',
  content: 'Selam',
  createdAt: DateTime.utc(2026, 8, 15, 12, 1),
);

class _FakeChatRepository implements ChatRepository {
  _FakeChatRepository({required List<ChatMessage> initialMessages})
    : latestMessages = initialMessages;

  final _events = StreamController<ChatRealtimeEvent>.broadcast();
  List<ChatMessage> latestMessages;
  ChatMessage? sentMessage;
  Object? sendError;
  String? lastSentContent;

  void emit(ChatRealtimeEvent event) => _events.add(event);

  Future<void> dispose() => _events.close();

  @override
  Future<ChatPage> getMessages({
    required String matchId,
    ChatMessage? before,
    int limit = 50,
  }) async => ChatPage(messages: latestMessages, hasMore: false);

  @override
  Future<ChatMessage> sendMessage({
    required String matchId,
    required String content,
  }) async {
    lastSentContent = content;
    if (sendError case final error?) throw error;
    return sentMessage ?? _message;
  }

  @override
  Stream<ChatRealtimeEvent> watchMatchMessages(String matchId) =>
      _events.stream;
}
