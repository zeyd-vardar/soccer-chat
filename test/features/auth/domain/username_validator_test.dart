import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/auth/domain/username_validator.dart';

void main() {
  group('UsernameValidator', () {
    test('accepts usernames matching the product rules', () {
      expect(UsernameValidator.isValid('ali_1905'), isTrue);
      expect(UsernameValidator.isValid('Abc'), isTrue);
      expect(UsernameValidator.isValid('a' * 20), isTrue);
    });

    test('rejects invalid length and characters', () {
      expect(UsernameValidator.isValid('ab'), isFalse);
      expect(UsernameValidator.isValid('a' * 21), isFalse);
      expect(UsernameValidator.isValid('ali-veli'), isFalse);
      expect(UsernameValidator.isValid('ali veli'), isFalse);
    });
  });
}
