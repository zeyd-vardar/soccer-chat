import '../../matches/domain/models/football_match.dart';
import '../../matches/domain/models/team.dart';
import 'demo_match_fixture.dart';

abstract final class DemoLeagueFixtures {
  static List<FootballMatch> all({DateTime? now}) {
    final base = now ?? DateTime.now();
    return [
      _match(
        'demo-pl',
        'premier-league',
        'Arsenal',
        'Liverpool',
        base,
        status: MatchStatus.secondHalf,
        homeScore: 2,
        awayScore: 1,
        minute: 67,
      ),
      _match(
        'demo-laliga',
        'la-liga',
        'Real Madrid',
        'Barcelona',
        base,
        kickoffOffset: const Duration(hours: 3),
      ),
      _match(
        'demo-bundesliga',
        'bundesliga',
        'Bayern München',
        'Borussia Dortmund',
        base,
        status: MatchStatus.secondHalf,
        homeScore: 1,
        awayScore: 1,
        minute: 54,
      ),
      _match(
        'demo-seriea',
        'serie-a',
        'Inter',
        'Juventus',
        base,
        kickoffOffset: const Duration(hours: 4),
      ),
      _match(
        'demo-ligue1',
        'ligue-1',
        'Paris Saint-Germain',
        'Marseille',
        base,
        status: MatchStatus.finished,
        homeScore: 3,
        awayScore: 1,
        minute: 90,
      ),
      DemoMatchFixture.initialMatch(
        now: base,
      ).copyWith(homeScore: 2, awayScore: 1, minute: 67),
      _match(
        'demo-eredivisie',
        'eredivisie',
        'Ajax',
        'PSV',
        base,
        kickoffOffset: const Duration(days: 1, hours: 2),
      ),
      _match(
        'demo-primeira',
        'primeira-liga',
        'Benfica',
        'Porto',
        base,
        status: MatchStatus.finished,
        homeScore: 1,
        awayScore: 1,
        minute: 90,
      ),
      _match(
        'demo-mls',
        'mls',
        'Inter Miami',
        'LA Galaxy',
        base,
        status: MatchStatus.firstHalf,
        homeScore: 1,
        awayScore: 0,
        minute: 32,
      ),
      _match(
        'demo-saudi',
        'saudi-pro-league',
        'Al Hilal',
        'Al Nassr',
        base,
        kickoffOffset: const Duration(days: 2),
      ),
      _match(
        'demo-brazil',
        'brazil-serie-a',
        'Flamengo',
        'Palmeiras',
        base,
        status: MatchStatus.secondHalf,
        homeScore: 2,
        awayScore: 2,
        minute: 76,
      ),
    ];
  }

  static List<FootballMatch> forLeague(String leagueId, {DateTime? now}) =>
      all(now: now).where((match) => match.leagueId == leagueId).toList();

  static FootballMatch? byId(String matchId, {DateTime? now}) => all(
    now: now,
  ).where((match) => match.providerMatchId == matchId).firstOrNull;

  static FootballMatch _match(
    String id,
    String leagueId,
    String home,
    String away,
    DateTime base, {
    MatchStatus status = MatchStatus.scheduled,
    int? homeScore,
    int? awayScore,
    int? minute,
    Duration kickoffOffset = Duration.zero,
  }) => FootballMatch(
    id: id,
    providerMatchId: id,
    leagueId: leagueId,
    status: status,
    kickoffTime: status == MatchStatus.scheduled
        ? base.add(kickoffOffset)
        : base.subtract(Duration(minutes: minute ?? 90)),
    homeTeam: Team(id: '$id-home', name: home, logoUrl: ''),
    awayTeam: Team(id: '$id-away', name: away, logoUrl: ''),
    homeScore: homeScore,
    awayScore: awayScore,
    minute: minute,
  );
}
