import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/auth/domain/auth_form_validator.dart';

void main() {
  test('rejects an invalid email address', () {
    expect(AuthFormValidator.email('invalid-email'), isNotNull);
    expect(AuthFormValidator.email('user@example.com'), isNull);
  });

  test('rejects a short password', () {
    expect(AuthFormValidator.password('Abc123'), isNotNull);
    expect(AuthFormValidator.password('Futbol123'), isNull);
  });

  test('rejects a password confirmation mismatch', () {
    expect(
      AuthFormValidator.passwordConfirmation('Futbol124', 'Futbol123'),
      'Şifreler eşleşmiyor.',
    );
    expect(
      AuthFormValidator.passwordConfirmation('Futbol123', 'Futbol123'),
      isNull,
    );
  });
}
