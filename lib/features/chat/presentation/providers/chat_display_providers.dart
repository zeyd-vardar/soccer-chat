import 'package:flutter_riverpod/legacy.dart';

enum ChatTextSize {
  small('Küçük', 13),
  medium('Orta', 15),
  large('Büyük', 18);

  const ChatTextSize(this.label, this.fontSize);

  final String label;
  final double fontSize;
}

final chatTextSizeProvider = StateProvider<ChatTextSize>(
  (ref) => ChatTextSize.medium,
);
