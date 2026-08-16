abstract final class ChatMessageValidator {
  static const int maxLength = 300;

  static String? validate(String value) {
    final content = value.trim();
    if (content.isEmpty) return 'Mesaj boş olamaz.';
    if (content.length > maxLength) {
      return 'Mesaj en fazla $maxLength karakter olabilir.';
    }
    return null;
  }
}
