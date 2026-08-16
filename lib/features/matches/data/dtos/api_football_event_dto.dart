import '../../../match_room/domain/models/match_event.dart';
import 'api_football_team_dto.dart';

class ApiFootballEventDto {
  const ApiFootballEventDto({
    required this.type,
    required this.detail,
    required this.team,
    required this.minute,
    this.extraMinute,
    this.player,
    this.relatedPlayer,
  });

  static ApiFootballEventDto? tryParse(Map<String, dynamic> json) {
    try {
      final time = json['time'] as Map<String, dynamic>? ?? const {};
      final teamJson = json['team'] as Map<String, dynamic>?;
      if (teamJson == null) return null;
      return ApiFootballEventDto(
        type: json['type'] as String? ?? '',
        detail: json['detail'] as String? ?? '',
        team: ApiFootballTeamDto.fromJson(teamJson),
        minute: time['elapsed'] as int? ?? 0,
        extraMinute: time['extra'] as int?,
        player: (json['player'] as Map<String, dynamic>?)?['name'] as String?,
        relatedPlayer:
            (json['assist'] as Map<String, dynamic>?)?['name'] as String?,
      );
    } on Object {
      return null;
    }
  }

  final String type;
  final String detail;
  final ApiFootballTeamDto team;
  final int minute;
  final int? extraMinute;
  final String? player;
  final String? relatedPlayer;

  MatchEvent? toDomain({
    required String matchId,
    required DateTime kickoffTime,
    required int index,
  }) {
    final eventType = _eventType(type, detail);
    if (eventType == null) return null;
    return MatchEvent(
      id: '$matchId-$minute-${eventType.name}-$index',
      matchId: matchId,
      type: eventType,
      team: team.toDomain(),
      player: player,
      relatedPlayer: relatedPlayer,
      minute: minute,
      extraMinute: extraMinute,
      timestamp: kickoffTime.add(
        Duration(minutes: minute + (extraMinute ?? 0)),
      ),
    );
  }

  static MatchEventType? _eventType(String type, String detail) {
    final normalizedType = type.toLowerCase();
    final normalizedDetail = detail.toLowerCase();
    if (normalizedDetail.contains('own goal')) return MatchEventType.ownGoal;
    if (normalizedDetail.contains('penalty')) return MatchEventType.penalty;
    if (normalizedType == 'goal') return MatchEventType.goal;
    if (normalizedDetail.contains('yellow')) return MatchEventType.yellowCard;
    if (normalizedDetail.contains('red')) return MatchEventType.redCard;
    if (normalizedType.contains('subst')) return MatchEventType.substitution;
    if (normalizedType == 'var') return MatchEventType.varReview;
    return null;
  }
}
