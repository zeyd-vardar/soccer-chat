import '../../features/auth/domain/models/app_user.dart';
import 'app_config.dart';

abstract final class ChatPolicy {
  static Duration cooldownFor(SubscriptionTier tier) => Duration(
    seconds: tier == SubscriptionTier.premium
        ? AppConfig.premiumChatCooldownSeconds
        : AppConfig.freeChatCooldownSeconds,
  );
}
