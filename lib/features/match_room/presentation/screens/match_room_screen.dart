import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../chat/presentation/widgets/match_chat_panel.dart';
import '../../../matches/domain/models/match_details.dart';
import '../../../matches/presentation/providers/matches_providers.dart';
import '../../../notifications/presentation/widgets/notification_preferences_button.dart';
import '../widgets/match_details_sheet.dart';
import '../widgets/match_last_event.dart';
import '../widgets/match_score_header.dart';

class MatchRoomScreen extends ConsumerWidget {
  const MatchRoomScreen({required this.matchId, super.key});

  final String matchId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(matchDetailsProvider(matchId));
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: details.when(
        data: (item) =>
            _MatchRoomContent(details: item, providerMatchId: matchId),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _MatchRoomError(
          onRetry: () => ref.invalidate(matchDetailsProvider(matchId)),
        ),
      ),
    );
  }
}

class _MatchRoomContent extends StatelessWidget {
  const _MatchRoomContent({
    required this.details,
    required this.providerMatchId,
  });

  final MatchDetails details;
  final String providerMatchId;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      MatchScoreHeader(
        match: details.match,
        onMenuPressed: () => showMatchDetailsSheet(
          context: context,
          match: details.match,
          events: details.events,
          isDemo: false,
          notificationSettings: NotificationPreferencesButton(
            matchId: providerMatchId,
          ),
        ),
      ),
      MatchLastEvent(events: details.events),
      Expanded(child: MatchChatPanel(matchId: providerMatchId)),
    ],
  );
}

class _MatchRoomError extends StatelessWidget {
  const _MatchRoomError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Canlı maç bilgileri alınamadı.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: onRetry, child: const Text('Tekrar dene')),
          ],
        ),
      ),
    ),
  );
}
