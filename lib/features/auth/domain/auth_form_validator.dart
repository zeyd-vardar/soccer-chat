abstract final class AuthFormValidator {
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _hasLetter = RegExp(r'[A-Za-z]');
  static final RegExp _hasNumber = RegExp(r'[0-9]');

  static String? email(String? value) {
    final normalized = value?.trim() ?? '';
    if (!_emailPattern.hasMatch(normalized)) {
      return 'Geçerli bir e-posta adresi girin.';
    }
    return null;
  }

  static String? password(String? value) {
    final password = value ?? '';
    if (password.length < 8) return 'Şifre en az 8 karakter olmalı.';
    if (password.length > 72) return 'Şifre en fazla 72 karakter olabilir.';
    if (!_hasLetter.hasMatch(password) || !_hasNumber.hasMatch(password)) {
      return 'Şifre en az bir harf ve bir sayı içermeli.';
    }
    return null;
  }

  static String? passwordConfirmation(String? value, String password) {
    if ((value ?? '').isEmpty) return 'Şifrenizi tekrar girin.';
    if (value != password) return 'Şifreler eşleşmiyor.';
    return null;
  }
}
