import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../demo/domain/demo_league_fixtures.dart';
import '../../../matches/domain/models/football_match.dart';
import '../../../matches/domain/models/league.dart';
import '../../../matches/presentation/providers/matches_providers.dart';
import '../widgets/league_list.dart';
import '../widgets/main_bottom_navigation.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _query = '';

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(AppConfig.homeSearchDebounceDuration, () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  void _clearSearch() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final leagues = ref.watch(enabledLeaguesProvider);
    final matches = ref.watch(searchableMatchesProvider);
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: TextField(
          key: const Key('home-search-field'),
          controller: _searchController,
          onChanged: _onSearchChanged,
          textInputAction: TextInputAction.search,
          decoration: InputDecoration(
            hintText: 'Lig veya maç ara...',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Aramayı temizle',
                    onPressed: _clearSearch,
                    icon: const Icon(Icons.close),
                  ),
            isDense: true,
          ),
        ),
      ),
      body: leagues.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stackTrace) =>
            _HomeError(onRetry: () => ref.invalidate(enabledLeaguesProvider)),
        data: (items) => _query.isEmpty
            ? _LeagueHome(leagues: items, onTap: _openLeague)
            : _SearchResults(
                query: _query,
                leagues: items,
                matches: matches.value ?? const [],
                matchesLoading: matches.isLoading,
                onLeagueTap: _openLeague,
                onMatchTap: _openMatch,
              ),
      ),
      bottomNavigationBar: const MainBottomNavigation(selectedIndex: 0),
    );
  }

  void _openLeague(League league) {
    context.pushNamed(
      AppRoute.leagueDetail.name,
      pathParameters: {'leagueId': league.id},
    );
  }

  void _openMatch(FootballMatch match) {
    final demo = DemoLeagueFixtures.byId(match.providerMatchId) != null;
    context.pushNamed(
      demo ? AppRoute.sampleMatch.name : AppRoute.matchRoom.name,
      pathParameters: {'matchId': match.providerMatchId},
    );
  }
}

class _LeagueHome extends StatelessWidget {
  const _LeagueHome({required this.leagues, required this.onTap});

  final List<League> leagues;
  final ValueChanged<League> onTap;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Text(
          'LİGLER',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: .6,
          ),
        ),
      ),
      const Divider(height: 1),
      Expanded(
        child: LeagueList(leagues: leagues, onLeagueTap: onTap),
      ),
    ],
  );
}

class _SearchResults extends StatelessWidget {
  const _SearchResults({
    required this.query,
    required this.leagues,
    required this.matches,
    required this.matchesLoading,
    required this.onLeagueTap,
    required this.onMatchTap,
  });

  final String query;
  final List<League> leagues;
  final List<FootballMatch> matches;
  final bool matchesLoading;
  final ValueChanged<League> onLeagueTap;
  final ValueChanged<FootballMatch> onMatchTap;

  @override
  Widget build(BuildContext context) {
    final leagueResults = leagues.where((league) {
      return '${league.name} ${league.country}'.toLowerCase().contains(query);
    }).toList();
    final matchResults = matches.where(_matchContainsQuery).toList();
    if (leagueResults.isEmpty && matchResults.isEmpty && !matchesLoading) {
      return const Center(child: Text('Sonuç bulunamadı.'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Arama Sonuçları', style: Theme.of(context).textTheme.titleLarge),
        if (leagueResults.isNotEmpty) ...[
          const _ResultHeader('LİGLER'),
          for (final league in leagueResults)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.emoji_events_outlined),
              title: Text(league.name),
              subtitle: Text(league.country),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onLeagueTap(league),
            ),
        ],
        if (matchResults.isNotEmpty) ...[
          const _ResultHeader('MAÇLAR'),
          for (final match in matchResults)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                match.isLive ? Icons.circle : Icons.sports_soccer,
                color: match.isLive ? Colors.redAccent : null,
                size: match.isLive ? 10 : 22,
              ),
              title: Text('${match.homeTeam.name} - ${match.awayTeam.name}'),
              subtitle: Text(_matchSubtitle(match)),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onMatchTap(match),
            ),
        ],
        if (matchesLoading)
          const Padding(
            padding: EdgeInsets.all(16),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
      ],
    );
  }

  bool _matchContainsQuery(FootballMatch match) {
    final haystack = '${match.homeTeam.name} ${match.awayTeam.name}'
        .toLowerCase();
    return query.split(RegExp(r'\s+')).every(haystack.contains);
  }

  String _matchSubtitle(FootballMatch match) {
    if (match.isLive) return 'Canlı • ${match.minute ?? 0}\'';
    if (match.status == MatchStatus.finished) return 'Tamamlandı';
    final time = TimeOfDay.fromDateTime(match.kickoffTime.toLocal());
    return 'Planlandı • ${time.hour.toString().padLeft(2, '0')}:'
        '${time.minute.toString().padLeft(2, '0')}';
  }
}

class _ResultHeader extends StatelessWidget {
  const _ResultHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20, bottom: 6),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w900),
    ),
  );
}

class _HomeError extends StatelessWidget {
  const _HomeError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.cloud_off_outlined, size: 48),
        const SizedBox(height: 12),
        const Text('Ligler yüklenemedi.'),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Tekrar dene')),
      ],
    ),
  );
}
