import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../../core/config/chat_policy.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../auth/domain/models/app_user.dart';
import '../../domain/chat_cooldown_exception.dart';
import '../../domain/chat_message_validator.dart';
import '../../domain/models/chat_message.dart';
import '../../domain/models/chat_realtime_event.dart';
import '../../domain/repositories/chat_repository.dart';

enum ChatMutation { none, initial, append, prepend }

class ChatController extends ChangeNotifier {
  ChatController(this._matchId, this._repository, this._currentUser);

  static const int maxMessagesInMemory = 500;

  final String _matchId;
  final ChatRepository _repository;
  final AppUser? _currentUser;
  StreamSubscription<ChatRealtimeEvent>? _realtimeSubscription;
  Timer? _cooldownTimer;
  DateTime? _cooldownEndsAt;
  bool _isSyncingAfterReconnect = false;
  bool _disposed = false;

  List<ChatMessage> messages = const [];
  bool isInitialLoading = true;
  bool isLoadingMore = false;
  bool isSending = false;
  bool hasMore = true;
  bool isConnected = false;
  String? errorMessage;
  int cooldownRemaining = 0;
  ChatMutation lastMutation = ChatMutation.none;

  Future<void> initialize() async {
    _realtimeSubscription = _repository
        .watchMatchMessages(_matchId)
        .listen(
          _handleRealtimeEvent,
          onError: (Object error) {
            isConnected = false;
            errorMessage = error is AppException
                ? error.message
                : 'Canlı sohbet bağlantısı kesildi.';
            _notifyListeners();
          },
        );
    try {
      final page = await _repository.getMessages(matchId: _matchId);
      messages = _merge(messages, page.messages);
      hasMore = page.hasMore && messages.length < maxMessagesInMemory;
      lastMutation = ChatMutation.initial;
    } on Object catch (error) {
      errorMessage = error is AppException
          ? error.message
          : 'Mesajlar yüklenemedi.';
    } finally {
      isInitialLoading = false;
      _notifyListeners();
    }
  }

  Future<void> retry() async {
    await _realtimeSubscription?.cancel();
    _realtimeSubscription = null;
    isInitialLoading = true;
    isConnected = false;
    errorMessage = null;
    _notifyListeners();
    await initialize();
  }

  Future<void> loadOlder() async {
    if (isLoadingMore || !hasMore || messages.isEmpty) return;
    if (messages.length >= maxMessagesInMemory) {
      hasMore = false;
      _notifyListeners();
      return;
    }
    isLoadingMore = true;
    _notifyListeners();
    try {
      final page = await _repository.getMessages(
        matchId: _matchId,
        before: messages.first,
      );
      messages = _merge(page.messages, messages);
      hasMore = page.hasMore && messages.length < maxMessagesInMemory;
      lastMutation = ChatMutation.prepend;
    } on Object catch (error) {
      errorMessage = error is AppException
          ? error.message
          : 'Eski mesajlar yüklenemedi.';
    } finally {
      isLoadingMore = false;
      _notifyListeners();
    }
  }

  Future<bool> send(String content) async {
    final validationError = ChatMessageValidator.validate(content);
    if (validationError != null) {
      errorMessage = validationError;
      _notifyListeners();
      return false;
    }
    if (_currentUser == null) {
      errorMessage = 'Mesaj göndermek için giriş yapmalısınız.';
      _notifyListeners();
      return false;
    }
    if (cooldownRemaining > 0 || isSending) return false;
    isSending = true;
    errorMessage = null;
    _notifyListeners();
    try {
      final message = await _repository.sendMessage(
        matchId: _matchId,
        content: content.trim(),
      );
      _appendMessage(message);
      _startCooldown();
      return true;
    } on Object catch (error) {
      errorMessage = error is AppException
          ? error.message
          : 'Mesaj gönderilemedi.';
      if (error is ChatCooldownException) {
        _startCooldown(seconds: error.remainingSeconds);
      }
      return false;
    } finally {
      isSending = false;
      _notifyListeners();
    }
  }

  void _handleRealtimeEvent(ChatRealtimeEvent event) {
    final message = event.message;
    if (message != null) {
      _appendMessage(message);
      return;
    }
    final connection = event.connection;
    if (connection == ChatRealtimeConnection.connected) {
      final reconnected = !isConnected && !isInitialLoading;
      isConnected = true;
      if (errorMessage == 'Canlı sohbet bağlantısı geçici olarak kesildi.') {
        errorMessage = null;
      }
      _notifyListeners();
      if (reconnected) unawaited(_syncAfterReconnect());
    } else if (connection == ChatRealtimeConnection.disconnected) {
      isConnected = false;
      errorMessage = 'Canlı sohbet bağlantısı geçici olarak kesildi.';
      _notifyListeners();
    }
  }

  Future<void> _syncAfterReconnect() async {
    if (_isSyncingAfterReconnect || _disposed) return;
    _isSyncingAfterReconnect = true;
    try {
      final page = await _repository.getMessages(matchId: _matchId);
      final previousCount = messages.length;
      messages = _merge(messages, page.messages);
      if (messages.length > previousCount) lastMutation = ChatMutation.append;
      _notifyListeners();
    } on Object {
      // The realtime channel remains active. A later reconnect or manual retry
      // performs another history sync without tearing down the current room.
    } finally {
      _isSyncingAfterReconnect = false;
    }
  }

  void _appendMessage(ChatMessage message) {
    messages = _merge(messages, [message]);
    isConnected = true;
    lastMutation = ChatMutation.append;
    _notifyListeners();
  }

  List<ChatMessage> _merge(
    List<ChatMessage> current,
    List<ChatMessage> incoming,
  ) {
    final byId = <String, ChatMessage>{
      for (final message in current) message.id: message,
      for (final message in incoming) message.id: message,
    };
    final result = byId.values.toList()
      ..sort((a, b) {
        final timestampOrder = a.createdAt.compareTo(b.createdAt);
        return timestampOrder != 0 ? timestampOrder : a.id.compareTo(b.id);
      });
    if (result.length <= maxMessagesInMemory) return result;
    return result.sublist(result.length - maxMessagesInMemory);
  }

  void _startCooldown({int? seconds}) {
    final duration = seconds == null
        ? ChatPolicy.cooldownFor(_currentUser!.subscriptionTier)
        : Duration(seconds: seconds);
    _cooldownEndsAt = DateTime.now().add(duration);
    _updateCooldown();
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _updateCooldown();
      if (cooldownRemaining == 0) _cooldownTimer?.cancel();
    });
  }

  void _updateCooldown() {
    final difference =
        _cooldownEndsAt?.difference(DateTime.now()).inSeconds ?? 0;
    cooldownRemaining = difference < 0 ? 0 : difference + 1;
    _notifyListeners();
  }

  void clearError() {
    errorMessage = null;
    _notifyListeners();
  }

  void _notifyListeners() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _cooldownTimer?.cancel();
    unawaited(_realtimeSubscription?.cancel());
    super.dispose();
  }
}
