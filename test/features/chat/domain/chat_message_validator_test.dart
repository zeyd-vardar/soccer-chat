import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/chat/domain/chat_message_validator.dart';

void main() {
  group('ChatMessageValidator', () {
    test('accepts a non-empty message up to 300 characters', () {
      expect(ChatMessageValidator.validate('Merhaba tribün!'), isNull);
      expect(ChatMessageValidator.validate('a' * 300), isNull);
    });

    test('rejects blank and overlong messages', () {
      expect(ChatMessageValidator.validate('   '), 'Mesaj boş olamaz.');
      expect(
        ChatMessageValidator.validate('a' * 301),
        'Mesaj en fazla 300 karakter olabilir.',
      );
    });
  });
}
