import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/access/feature_access_policy.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../shared/widgets/auth_required_panel.dart';
import '../../domain/models/notification_preference.dart';
import '../providers/notification_providers.dart';

class NotificationPreferencesButton extends ConsumerWidget {
  const NotificationPreferencesButton({required this.matchId, super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canManage = FeatureAccessPolicy.allows(
      ref.watch(appSessionProvider),
      FeaturePermission.manageNotifications,
    );
    if (!canManage) {
      return OutlinedButton.icon(
        key: const Key('guest-notifications-button'),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          builder: (context) => const AuthRequiredPanel(
            message: 'Maç bildirimleri için hesap oluşturmanız gerekiyor.',
          ),
        ),
        icon: const Icon(Icons.notifications_none),
        label: const Text('Bildirimler'),
      );
    }
    final controller = ref.watch(
      notificationPreferenceControllerProvider(matchId),
    );
    final enabled = controller.preference?.anyEnabled ?? false;
    return OutlinedButton.icon(
      onPressed: controller.isLoading
          ? null
          : () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              showDragHandle: true,
              builder: (context) => _PreferenceSheet(matchId: matchId),
            ),
      icon: Icon(
        enabled ? Icons.notifications_active : Icons.notifications_none,
      ),
      label: const Text('Bildirimler'),
    );
  }
}

class _PreferenceSheet extends ConsumerWidget {
  const _PreferenceSheet({required this.matchId});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = ref.watch(
      notificationPreferenceControllerProvider(matchId),
    );
    final preference = controller.preference;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: controller.isLoading || preference == null
            ? const SizedBox(
                height: 260,
                child: Center(child: CircularProgressIndicator()),
              )
            : ListView(
                shrinkWrap: true,
                children: [
                  Text(
                    'Maç bildirimleri',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  const Text('Bildirim almak istediğiniz olayları seçin.'),
                  if (controller.errorMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        controller.errorMessage!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  for (final type in MatchNotificationType.values)
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(_label(type)),
                      secondary: Text(
                        _icon(type),
                        style: const TextStyle(fontSize: 21),
                      ),
                      value: preference.isEnabled(type),
                      onChanged: controller.isSaving
                          ? null
                          : (value) => controller.setEnabled(type, value),
                    ),
                ],
              ),
      ),
    );
  }

  String _label(MatchNotificationType type) => switch (type) {
    MatchNotificationType.goal => 'Gol',
    MatchNotificationType.yellowCard => 'Sarı kart',
    MatchNotificationType.redCard => 'Kırmızı kart',
    MatchNotificationType.substitution => 'Oyuncu değişikliği',
    MatchNotificationType.matchStart => 'Maç başlangıcı',
    MatchNotificationType.halftime => 'İlk yarı sonucu',
    MatchNotificationType.fulltime => 'Maç sonucu',
  };

  String _icon(MatchNotificationType type) => switch (type) {
    MatchNotificationType.goal => '⚽',
    MatchNotificationType.yellowCard => '🟨',
    MatchNotificationType.redCard => '🟥',
    MatchNotificationType.substitution => '🔄',
    MatchNotificationType.matchStart => '▶️',
    MatchNotificationType.halftime => '⏸️',
    MatchNotificationType.fulltime => '🏁',
  };
}
