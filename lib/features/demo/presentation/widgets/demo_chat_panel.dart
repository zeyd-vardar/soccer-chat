import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/access/feature_access_policy.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../shared/widgets/auth_required_panel.dart';
import '../../../chat/domain/models/chat_message.dart';
import '../../../chat/presentation/widgets/match_chat_panel.dart';
import '../../../chat/presentation/widgets/chat_text_size_selector.dart';
import '../../domain/demo_match_fixture.dart';

class DemoChatPanel extends ConsumerStatefulWidget {
  const DemoChatPanel({super.key});

  @override
  ConsumerState<DemoChatPanel> createState() => _DemoChatPanelState();
}

class _DemoChatPanelState extends ConsumerState<DemoChatPanel> {
  final _inputController = TextEditingController();
  final _scrollController = ScrollController();
  late final List<ChatMessage> _messages = DemoMatchFixture.chatMessages();
  Timer? _cooldownTimer;
  int _cooldownRemaining = 0;

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final content = _inputController.text.trim();
    if (content.isEmpty) return;
    setState(() {
      _messages.add(
        ChatMessage(
          id: 'demo-local-${DateTime.now().microsecondsSinceEpoch}',
          matchId: DemoMatchFixture.matchId,
          userId: 'demo-current-user',
          username: 'Sen',
          content: content,
          createdAt: DateTime.now(),
        ),
      );
      _cooldownRemaining = AppConfig.freeChatCooldownSeconds;
      _inputController.clear();
    });
    _cooldownTimer?.cancel();
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() => _cooldownRemaining--);
      if (_cooldownRemaining <= 0) timer.cancel();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final canSend = FeatureAccessPolicy.allows(
      ref.watch(appSessionProvider),
      FeaturePermission.sendMessage,
    );
    return Column(
      children: [
        Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: const Row(
            children: [
              Text('CANLI SOHBET'),
              Spacer(),
              ChatTextSizeSelector(),
              SizedBox(width: 8),
              Icon(Icons.wifi, size: 16, color: Colors.green),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            itemCount: _messages.length,
            itemBuilder: (context, index) {
              final message = _messages[index];
              return ChatMessageItem(
                message: message,
                isMine: message.userId == 'demo-current-user',
              );
            },
          ),
        ),
        if (canSend)
          ChatComposer(
            controller: _inputController,
            cooldownRemaining: _cooldownRemaining,
            isSending: false,
            onSend: _send,
          )
        else
          SafeArea(
            top: false,
            child: InkWell(
              key: const Key('guest-chat-composer'),
              onTap: () => showModalBottomSheet<void>(
                context: context,
                showDragHandle: true,
                builder: (context) => const AuthRequiredPanel(
                  message:
                      'Sohbete katılmak için hesap oluşturun veya giriş yapın.',
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox(
                  width: double.infinity,
                  child: Text(
                    'Sohbeti okuyabilirsiniz. Mesaj göndermek için giriş yapın.',
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
