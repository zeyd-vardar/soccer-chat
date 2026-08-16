import 'package:equatable/equatable.dart';

import 'team.dart';

enum MatchStatus {
  scheduled,
  firstHalf,
  halftime,
  secondHalf,
  finished,
  postponed,
  cancelled,
}

class FootballMatch extends Equatable {
  const FootballMatch({
    required this.id,
    required this.providerMatchId,
    required this.leagueId,
    required this.status,
    required this.kickoffTime,
    required this.homeTeam,
    required this.awayTeam,
    this.homeScore,
    this.awayScore,
    this.minute,
  });

  final String id;
  final String providerMatchId;
  final String leagueId;
  final MatchStatus status;
  final DateTime kickoffTime;
  final Team homeTeam;
  final Team awayTeam;
  final int? homeScore;
  final int? awayScore;
  final int? minute;

  bool get isLive => const {
    MatchStatus.firstHalf,
    MatchStatus.halftime,
    MatchStatus.secondHalf,
  }.contains(status);

  FootballMatch copyWith({
    MatchStatus? status,
    int? homeScore,
    int? awayScore,
    int? minute,
  }) => FootballMatch(
    id: id,
    providerMatchId: providerMatchId,
    leagueId: leagueId,
    status: status ?? this.status,
    kickoffTime: kickoffTime,
    homeTeam: homeTeam,
    awayTeam: awayTeam,
    homeScore: homeScore ?? this.homeScore,
    awayScore: awayScore ?? this.awayScore,
    minute: minute ?? this.minute,
  );

  @override
  List<Object?> get props => [
    id,
    providerMatchId,
    leagueId,
    status,
    kickoffTime,
    homeTeam,
    awayTeam,
    homeScore,
    awayScore,
    minute,
  ];
}
