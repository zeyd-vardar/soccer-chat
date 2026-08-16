import '../../domain/models/football_match.dart';
import 'api_football_team_dto.dart';

class ApiFootballMatchDto {
  const ApiFootballMatchDto({
    required this.fixtureId,
    required this.leagueProviderId,
    required this.statusCode,
    required this.kickoffTime,
    required this.homeTeam,
    required this.awayTeam,
    this.homeScore,
    this.awayScore,
    this.minute,
  });

  static ApiFootballMatchDto? tryParse(Map<String, dynamic> json) {
    try {
      final fixture = json['fixture'] as Map<String, dynamic>?;
      final league = json['league'] as Map<String, dynamic>?;
      final teams = json['teams'] as Map<String, dynamic>?;
      final goals = json['goals'] as Map<String, dynamic>? ?? const {};
      final status = fixture?['status'] as Map<String, dynamic>? ?? const {};
      final id = fixture?['id'];
      final date = DateTime.tryParse(fixture?['date'] as String? ?? '');
      final home = teams?['home'] as Map<String, dynamic>?;
      final away = teams?['away'] as Map<String, dynamic>?;
      if (id == null || date == null || home == null || away == null) {
        return null;
      }
      return ApiFootballMatchDto(
        fixtureId: id.toString(),
        leagueProviderId: (league?['id'] ?? '').toString(),
        statusCode: status['short'] as String? ?? 'TBD',
        kickoffTime: date,
        homeTeam: ApiFootballTeamDto.fromJson(home),
        awayTeam: ApiFootballTeamDto.fromJson(away),
        homeScore: goals['home'] as int?,
        awayScore: goals['away'] as int?,
        minute: status['elapsed'] as int?,
      );
    } on Object {
      return null;
    }
  }

  final String fixtureId;
  final String leagueProviderId;
  final String statusCode;
  final DateTime kickoffTime;
  final ApiFootballTeamDto homeTeam;
  final ApiFootballTeamDto awayTeam;
  final int? homeScore;
  final int? awayScore;
  final int? minute;

  FootballMatch toDomain({required String leagueId}) => FootballMatch(
    id: fixtureId,
    providerMatchId: fixtureId,
    leagueId: leagueId,
    status: _statusFromCode(statusCode),
    kickoffTime: kickoffTime,
    homeTeam: homeTeam.toDomain(),
    awayTeam: awayTeam.toDomain(),
    homeScore: homeScore,
    awayScore: awayScore,
    minute: minute,
  );

  static MatchStatus _statusFromCode(String code) => switch (code) {
    '1H' => MatchStatus.firstHalf,
    'HT' || 'BT' => MatchStatus.halftime,
    '2H' || 'ET' || 'P' => MatchStatus.secondHalf,
    'FT' || 'AET' || 'PEN' => MatchStatus.finished,
    'PST' => MatchStatus.postponed,
    'CANC' || 'ABD' || 'AWD' || 'WO' => MatchStatus.cancelled,
    _ => MatchStatus.scheduled,
  };
}
