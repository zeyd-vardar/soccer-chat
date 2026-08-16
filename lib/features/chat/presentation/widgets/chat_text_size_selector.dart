import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/chat_display_providers.dart';

class ChatTextSizeSelector extends ConsumerWidget {
  const ChatTextSizeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(chatTextSizeProvider);
    return PopupMenuButton<ChatTextSize>(
      key: const Key('chat-text-size-selector'),
      tooltip: 'Mesaj yazı boyutu',
      initialValue: selected,
      onSelected: (value) =>
          ref.read(chatTextSizeProvider.notifier).state = value,
      itemBuilder: (context) => [
        for (final size in ChatTextSize.values)
          PopupMenuItem(
            value: size,
            child: Row(
              children: [
                SizedBox(
                  width: 30,
                  child: Text('Aa', style: TextStyle(fontSize: size.fontSize)),
                ),
                const SizedBox(width: 8),
                Text(size.label),
                if (size == selected) ...[
                  const Spacer(),
                  const Icon(Icons.check, size: 18),
                ],
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).dividerColor),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          'Aa ${selected.label}',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ),
    );
  }
}
