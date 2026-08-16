abstract final class UsernameValidator {
  static final RegExp _pattern = RegExp(r'^[a-zA-Z0-9_]{3,20}$');

  static bool isValid(String value) => _pattern.hasMatch(value);
}
