import '../../../core/errors/app_exception.dart';

class ChatCooldownException extends AppException {
  const ChatCooldownException(this.remainingSeconds, {super.cause})
    : super('Tekrar mesaj göndermek için $remainingSeconds saniye bekleyin.');

  final int remainingSeconds;
}
