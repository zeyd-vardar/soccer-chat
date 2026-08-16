import '../../../match_room/domain/models/match_event.dart';
import '../../domain/models/football_match.dart';
import '../../domain/models/league.dart';
import '../../domain/models/league_catalog.dart';
import '../../domain/models/match_details.dart';
import '../../domain/models/team.dart';
import '../../domain/providers/football_data_provider.dart';

class MockFootballDataProvider implements FootballDataProvider {
  static const superLig = League(
    id: 'super-lig',
    providerId: '203',
    name: 'Trendyol Süper Lig',
    country: 'Türkiye',
    logoUrl: '',
    isEnabled: true,
  );

  static const _galatasaray = Team(id: '645', name: 'Galatasaray', logoUrl: '');
  static const _fenerbahce = Team(id: '611', name: 'Fenerbahçe', logoUrl: '');
  static const _besiktas = Team(id: '549', name: 'Beşiktaş', logoUrl: '');
  static const _trabzonspor = Team(id: '998', name: 'Trabzonspor', logoUrl: '');

  late final List<FootballMatch> _matches = [
    FootballMatch(
      id: '9000001',
      providerMatchId: '9000001',
      leagueId: superLig.id,
      status: MatchStatus.secondHalf,
      kickoffTime: DateTime.now().subtract(const Duration(minutes: 67)),
      homeTeam: _galatasaray,
      awayTeam: _fenerbahce,
      homeScore: 2,
      awayScore: 1,
      minute: 67,
    ),
    FootballMatch(
      id: '9000002',
      providerMatchId: '9000002',
      leagueId: superLig.id,
      status: MatchStatus.scheduled,
      kickoffTime: DateTime.now().add(const Duration(hours: 3)),
      homeTeam: _besiktas,
      awayTeam: _trabzonspor,
    ),
    FootballMatch(
      id: '9000003',
      providerMatchId: '9000003',
      leagueId: superLig.id,
      status: MatchStatus.scheduled,
      kickoffTime: DateTime.now().add(const Duration(days: 3)),
      homeTeam: _trabzonspor,
      awayTeam: _galatasaray,
    ),
  ];

  @override
  Future<List<League>> getLeagues() async => LeagueCatalog.enabled;

  @override
  Future<List<FootballMatch>> getMatches({
    required League league,
    required int season,
    required DateTime from,
    required DateTime to,
  }) async => _matches.where((match) => match.leagueId == league.id).toList();

  @override
  Future<MatchDetails> getMatchDetails(String providerMatchId) async {
    final match = _matches.firstWhere(
      (item) => item.providerMatchId == providerMatchId,
    );
    return MatchDetails(match: match, events: _eventsFor(match));
  }

  @override
  Future<List<MatchEvent>> getMatchEvents(String providerMatchId) async =>
      (await getMatchDetails(providerMatchId)).events;

  List<MatchEvent> _eventsFor(FootballMatch match) {
    if (!match.isLive) return const [];
    return [
      MatchEvent(
        id: '${match.id}-goal-58',
        matchId: match.id,
        type: MatchEventType.goal,
        team: _galatasaray,
        player: 'A. Yılmaz',
        relatedPlayer: 'B. Demir',
        minute: 58,
        timestamp: match.kickoffTime.add(const Duration(minutes: 58)),
      ),
      MatchEvent(
        id: '${match.id}-yellow-51',
        matchId: match.id,
        type: MatchEventType.yellowCard,
        team: _fenerbahce,
        player: 'C. Kaya',
        minute: 51,
        timestamp: match.kickoffTime.add(const Duration(minutes: 51)),
      ),
      MatchEvent(
        id: '${match.id}-sub-46',
        matchId: match.id,
        type: MatchEventType.substitution,
        team: _galatasaray,
        player: 'D. Çelik',
        relatedPlayer: 'E. Şahin',
        minute: 46,
        timestamp: match.kickoffTime.add(const Duration(minutes: 46)),
      ),
    ];
  }
}
