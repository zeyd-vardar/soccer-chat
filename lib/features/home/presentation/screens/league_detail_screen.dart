import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../demo/domain/demo_league_fixtures.dart';
import '../../../matches/domain/models/football_match.dart';
import '../../../matches/domain/models/league_catalog.dart';
import '../../../matches/presentation/providers/matches_providers.dart';
import '../../../matches/presentation/widgets/match_card.dart';

class LeagueDetailScreen extends ConsumerWidget {
  const LeagueDetailScreen({required this.leagueId, super.key});

  final String leagueId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final league = LeagueCatalog.byId(leagueId);
    final matches = ref.watch(leagueMatchesProvider(leagueId));
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(league?.name ?? 'Lig'),
            if (league != null)
              Text(league.country, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
      body: matches.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) => _LeagueError(
          onRetry: () => ref.invalidate(leagueMatchesProvider(leagueId)),
        ),
        data: (items) => _LeagueMatchesList(
          matches: items,
          onRefresh: () => ref.refresh(leagueMatchesProvider(leagueId).future),
        ),
      ),
    );
  }
}

class _LeagueMatchesList extends StatelessWidget {
  const _LeagueMatchesList({required this.matches, required this.onRefresh});

  final List<FootballMatch> matches;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final live = matches.where((match) => match.isLive).toList();
    final todayMatches = matches.where((match) {
      final kickoff = match.kickoffTime.toLocal();
      return !match.isLive &&
          match.status != MatchStatus.finished &&
          !kickoff.isBefore(today) &&
          kickoff.isBefore(tomorrow);
    }).toList();
    final upcoming = matches.where((match) {
      return match.status == MatchStatus.scheduled &&
          !match.kickoffTime.toLocal().isBefore(tomorrow);
    }).toList();
    final finished = matches
        .where((match) => match.status == MatchStatus.finished)
        .toList();
    return RefreshIndicator(
      onRefresh: onRefresh,
      child: matches.isEmpty
          ? const _LeagueEmpty()
          : ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                _MatchSection(title: 'CANLI', matches: live, live: true),
                _MatchSection(title: 'BUGÜN', matches: todayMatches),
                _MatchSection(title: 'YAKLAŞAN', matches: upcoming),
                _MatchSection(title: 'TAMAMLANAN', matches: finished),
              ],
            ),
    );
  }
}

class _MatchSection extends StatelessWidget {
  const _MatchSection({
    required this.title,
    required this.matches,
    this.live = false,
  });

  final String title;
  final List<FootballMatch> matches;
  final bool live;

  @override
  Widget build(BuildContext context) {
    if (matches.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (live) ...[
                const Icon(Icons.circle, size: 9, color: Colors.redAccent),
                const SizedBox(width: 6),
              ],
              Text(
                title,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final match in matches)
            MatchCard(
              match: match,
              isDemo: false,
              onTap: () => _openMatch(context, match),
            ),
        ],
      ),
    );
  }

  void _openMatch(BuildContext context, FootballMatch match) {
    final demo = DemoLeagueFixtures.byId(match.providerMatchId) != null;
    context.pushNamed(
      demo ? AppRoute.sampleMatch.name : AppRoute.matchRoom.name,
      pathParameters: {'matchId': match.providerMatchId},
    );
  }
}

class _LeagueEmpty extends StatelessWidget {
  const _LeagueEmpty();

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    children: const [
      SizedBox(height: 150),
      Icon(Icons.event_busy, size: 48),
      SizedBox(height: 12),
      Text(
        'Bu lig için şu anda gösterilecek maç bulunmuyor.',
        textAlign: TextAlign.center,
      ),
    ],
  );
}

class _LeagueError extends StatelessWidget {
  const _LeagueError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off_outlined, size: 48),
        const SizedBox(height: 12),
        const Text('Fikstür bilgisi alınamadı.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Tekrar dene')),
      ],
    ),
  );
}
