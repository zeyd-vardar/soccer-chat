import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/access/feature_access_policy.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../shared/widgets/auth_required_panel.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/chat_message_validator.dart';
import '../../domain/models/chat_message.dart';
import '../controllers/chat_controller.dart';
import '../providers/chat_providers.dart';
import '../providers/chat_display_providers.dart';
import 'chat_text_size_selector.dart';

class MatchChatPanel extends ConsumerStatefulWidget {
  const MatchChatPanel({required this.matchId, super.key});

  final String matchId;

  @override
  ConsumerState<MatchChatPanel> createState() => _MatchChatPanelState();
}

class _MatchChatPanelState extends ConsumerState<MatchChatPanel> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  int _lastMessageCount = 0;
  int _unreadCount = 0;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadOlder(ChatController controller) async {
    if (!_scrollController.hasClients) return;
    final oldExtent = _scrollController.position.maxScrollExtent;
    final oldOffset = _scrollController.offset;
    await controller.loadOlder();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final addedExtent =
          _scrollController.position.maxScrollExtent - oldExtent;
      _scrollController.jumpTo(oldOffset + addedExtent);
    });
  }

  bool get _nearBottom =>
      !_scrollController.hasClients ||
      _scrollController.position.maxScrollExtent - _scrollController.offset <
          90;

  void _handleNewMessages(ChatController controller) {
    final added = controller.messages.length - _lastMessageCount;
    final isAppend =
        added > 0 && controller.lastMutation == ChatMutation.append;
    _lastMessageCount = controller.messages.length;
    if (!isAppend) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_nearBottom) {
        _scrollToBottom();
      } else {
        setState(() => _unreadCount += added);
      }
    });
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
    );
    if (_unreadCount > 0) setState(() => _unreadCount = 0);
  }

  @override
  Widget build(BuildContext context) {
    final controller = ref.watch(chatControllerProvider(widget.matchId));
    final currentUserId = ref.watch(authStateProvider).value?.id;
    final session = ref.watch(appSessionProvider);
    final canSend = FeatureAccessPolicy.allows(
      session,
      FeaturePermission.sendMessage,
    );
    _handleNewMessages(controller);
    return Column(
      children: [
        _ChatStatusBar(controller: controller),
        Expanded(
          child: Stack(
            children: [
              _messageList(controller, currentUserId),
              if (_unreadCount > 0)
                Positioned(
                  right: 12,
                  bottom: 10,
                  child: FilledButton.tonalIcon(
                    onPressed: _scrollToBottom,
                    icon: const Icon(Icons.arrow_downward, size: 16),
                    label: Text('$_unreadCount yeni mesaj'),
                  ),
                ),
            ],
          ),
        ),
        if (controller.errorMessage != null)
          _ChatError(
            message: controller.errorMessage!,
            showRetry: controller.messages.isEmpty,
            onRetry: controller.retry,
          ),
        if (canSend)
          ChatComposer(
            controller: _messageController,
            cooldownRemaining: controller.cooldownRemaining,
            isSending: controller.isSending,
            onSend: () async {
              final sent = await controller.send(_messageController.text);
              if (sent) _messageController.clear();
            },
          )
        else
          const _GuestChatComposer(),
      ],
    );
  }

  Widget _messageList(ChatController controller, String? currentUserId) {
    if (controller.isInitialLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (controller.messages.isEmpty) {
      return const Center(child: Text('İlk mesajı sen gönder.'));
    }
    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels <= 60 && controller.hasMore) {
          _loadOlder(controller);
        }
        if (_unreadCount > 0 && _nearBottom) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && _unreadCount > 0) setState(() => _unreadCount = 0);
          });
        }
        return false;
      },
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        itemCount:
            controller.messages.length + (controller.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (controller.isLoadingMore && index == 0) {
            return const Padding(
              padding: EdgeInsets.all(8),
              child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
            );
          }
          final messageIndex = index - (controller.isLoadingMore ? 1 : 0);
          final message = controller.messages[messageIndex];
          return ChatMessageItem(
            message: message,
            isMine: message.userId == currentUserId,
          );
        },
      ),
    );
  }
}

class _GuestChatComposer extends StatelessWidget {
  const _GuestChatComposer();

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: InkWell(
      key: const Key('guest-chat-composer'),
      onTap: () => showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (context) => const AuthRequiredPanel(
          message: 'Sohbete katılmak için hesap oluşturun veya giriş yapın.',
        ),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: Theme.of(context).dividerColor),
          ),
        ),
        child: const Text(
          'Sohbeti okuyabilirsiniz. Mesaj göndermek için giriş yapın.',
        ),
      ),
    ),
  );
}

class _ChatStatusBar extends StatelessWidget {
  const _ChatStatusBar({required this.controller});

  final ChatController controller;

  @override
  Widget build(BuildContext context) => Container(
    height: 42,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    decoration: BoxDecoration(
      border: Border(bottom: BorderSide(color: Theme.of(context).dividerColor)),
    ),
    child: Row(
      children: [
        Text(
          'CANLI SOHBET',
          style: Theme.of(
            context,
          ).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const Spacer(),
        const ChatTextSizeSelector(),
        const SizedBox(width: 8),
        Icon(
          controller.isConnected ? Icons.wifi : Icons.wifi_off,
          size: 16,
          color: controller.isConnected ? Colors.green : Colors.orange,
          semanticLabel: controller.isConnected
              ? 'Sohbet bağlı'
              : 'Sohbet yeniden bağlanıyor',
        ),
      ],
    ),
  );
}

class ChatMessageItem extends ConsumerWidget {
  const ChatMessageItem({
    required this.message,
    required this.isMine,
    super.key,
  });

  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final time = TimeOfDay.fromDateTime(
      message.createdAt.toLocal(),
    ).format(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundImage: message.avatarUrl == null
                ? null
                : NetworkImage(message.avatarUrl!),
            child: message.avatarUrl == null
                ? Text(
                    message.username.isEmpty
                        ? '?'
                        : message.username.characters.first.toUpperCase(),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        message.username,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isMine
                              ? Theme.of(context).colorScheme.primary
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  message.content,
                  key: ValueKey('chat-message-content-${message.id}'),
                  style: TextStyle(
                    fontSize: ref.watch(chatTextSizeProvider).fontSize,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            time,
            key: ValueKey('chat-message-time-${message.id}'),
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class ChatComposer extends StatelessWidget {
  const ChatComposer({
    required this.controller,
    required this.cooldownRemaining,
    required this.isSending,
    required this.onSend,
    this.hintText = 'Mesajınızı yazın...',
    super.key,
  });

  final TextEditingController controller;
  final int cooldownRemaining;
  final bool isSending;
  final Future<void> Function() onSend;
  final String hintText;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 8, 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    maxLength: ChatMessageValidator.maxLength,
                    buildCounter:
                        (
                          _, {
                          required currentLength,
                          required isFocused,
                          maxLength,
                        }) => null,
                    decoration: InputDecoration(
                      hintText: hintText,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  tooltip: 'Mesaj gönder',
                  onPressed: cooldownRemaining > 0 || isSending ? null : onSend,
                  icon: isSending
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.send_rounded),
                ),
              ],
            ),
            if (cooldownRemaining > 0)
              Align(
                alignment: Alignment.centerRight,
                child: Padding(
                  padding: const EdgeInsets.only(top: 3, right: 4),
                  child: Text(
                    'Tekrar gönderebilmek için $cooldownRemaining sn',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}

class _ChatError extends StatelessWidget {
  const _ChatError({
    required this.message,
    required this.showRetry,
    required this.onRetry,
  });

  final String message;
  final bool showRetry;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Text(
            message,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        if (showRetry)
          TextButton(onPressed: onRetry, child: const Text('Tekrar dene')),
      ],
    ),
  );
}
