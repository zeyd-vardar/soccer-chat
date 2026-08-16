import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import '../../domain/chat_cooldown_exception.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_page.dart';
import '../../domain/models/chat_realtime_event.dart';
import '../../domain/repositories/chat_repository.dart';
import '../models/chat_message_model.dart';

class SupabaseChatRepository implements ChatRepository {
  SupabaseChatRepository(this._client);

  final SupabaseClient _client;
  final Map<String, Map<String, dynamic>> _profileCache = {};

  static const _messageSelect =
      'id, match_id, user_id, content, created_at, '
      'profiles!messages_user_id_fkey(username, avatar_url)';

  @override
  Future<ChatPage> getMessages({
    required String matchId,
    ChatMessage? before,
    int limit = 50,
  }) async {
    try {
      var query = _client
          .from('messages')
          .select(_messageSelect)
          .eq('match_id', matchId)
          .isFilter('deleted_at', null);
      if (before != null) {
        final cursorTime = before.createdAt.toUtc().toIso8601String();
        query = query.or(
          'created_at.lt.$cursorTime,and(created_at.eq.$cursorTime,id.lt.${before.id})',
        );
      }
      final rows = await query
          .order('created_at', ascending: false)
          .order('id', ascending: false)
          .limit(limit);
      final messages = rows
          .whereType<Map<String, dynamic>>()
          .map(ChatMessageModel.fromJson)
          .map((item) => item.toDomain())
          .toList()
          .reversed
          .toList();
      for (final row in rows.whereType<Map<String, dynamic>>()) {
        final profile = row['profiles'];
        if (profile is Map<String, dynamic>) {
          _cacheProfile(row['user_id'] as String, profile);
        }
      }
      return ChatPage(messages: messages, hasMore: messages.length == limit);
    } on Object catch (error) {
      throw AppException('Mesaj geçmişi yüklenemedi.', cause: error);
    }
  }

  @override
  Stream<ChatRealtimeEvent> watchMatchMessages(String matchId) {
    late final StreamController<ChatRealtimeEvent> controller;
    late final RealtimeChannel channel;

    Future<void> handleRecord(Map<String, dynamic> record) async {
      try {
        final userId = record['user_id'] as String;
        final profile = await _profileFor(userId);
        if (!controller.isClosed) {
          controller.add(
            ChatRealtimeEvent.message(
              ChatMessageModel.fromJson(record, profile: profile).toDomain(),
            ),
          );
        }
      } on Object catch (error, stackTrace) {
        if (!controller.isClosed) controller.addError(error, stackTrace);
      }
    }

    controller = StreamController<ChatRealtimeEvent>(
      onListen: () {
        channel = _client
            .channel('match-chat-$matchId')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'messages',
              filter: PostgresChangeFilter(
                type: PostgresChangeFilterType.eq,
                column: 'match_id',
                value: matchId,
              ),
              callback: (payload) => unawaited(handleRecord(payload.newRecord)),
            )
            .subscribe((status, error) {
              if (controller.isClosed) return;
              if (status == RealtimeSubscribeStatus.subscribed) {
                controller.add(
                  const ChatRealtimeEvent.connection(
                    ChatRealtimeConnection.connected,
                  ),
                );
              } else {
                controller.add(
                  const ChatRealtimeEvent.connection(
                    ChatRealtimeConnection.disconnected,
                  ),
                );
              }
            });
      },
      onCancel: () async {
        await _client.removeChannel(channel);
      },
    );
    return controller.stream;
  }

  Future<Map<String, dynamic>> _profileFor(String userId) async {
    final cached = _profileCache[userId];
    if (cached != null) return cached;
    final profile = await _client
        .from('profiles')
        .select('username, avatar_url')
        .eq('id', userId)
        .single();
    _cacheProfile(userId, profile);
    return profile;
  }

  void _cacheProfile(String userId, Map<String, dynamic> profile) {
    _profileCache.remove(userId);
    _profileCache[userId] = profile;
    if (_profileCache.length > 500) {
      _profileCache.remove(_profileCache.keys.first);
    }
  }

  @override
  Future<ChatMessage> sendMessage({
    required String matchId,
    required String content,
  }) async {
    try {
      final row = await _client
          .rpc(
            'send_match_message',
            params: {'p_match_id': matchId, 'p_content': content.trim()},
          )
          .single();
      final userId = row['user_id'] as String;
      return ChatMessageModel.fromJson(
        row,
        profile: await _profileFor(userId),
      ).toDomain();
    } on PostgrestException catch (error) {
      final message = error.message;
      if (message.contains('chat_cooldown')) {
        final seconds = int.tryParse(
          RegExp(r'chat_cooldown:(\d+)').firstMatch(message)?.group(1) ?? '',
        );
        throw ChatCooldownException(seconds ?? 1, cause: error);
      }
      if (message.contains('message_url_spam')) {
        throw const AppException('Mesaj çok fazla bağlantı içeriyor.');
      }
      if (message.contains('message_invalid')) {
        throw const AppException('Mesaj 1–300 karakter arasında olmalı.');
      }
      if (message.contains('match_id_invalid')) {
        throw const AppException('Geçersiz maç odası.');
      }
      if (message.contains('match_not_registered')) {
        throw const AppException(
          'Bu maçın sohbet odası henüz kullanıma hazır değil.',
        );
      }
      throw AppException(
        'Mesaj gönderilemedi. Lütfen tekrar deneyin.',
        cause: error,
      );
    } on Object catch (error) {
      throw AppException(
        'Mesaj gönderilemedi. Lütfen tekrar deneyin.',
        cause: error,
      );
    }
  }
}
