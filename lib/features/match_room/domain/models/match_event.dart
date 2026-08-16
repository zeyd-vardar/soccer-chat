import 'package:equatable/equatable.dart';

import '../../../matches/domain/models/team.dart';

enum MatchEventType {
  goal,
  yellowCard,
  redCard,
  substitution,
  varReview,
  penalty,
  ownGoal,
  halftime,
  fulltime,
}

class MatchEvent extends Equatable {
  const MatchEvent({
    required this.id,
    required this.matchId,
    required this.type,
    required this.team,
    required this.minute,
    required this.timestamp,
    this.player,
    this.relatedPlayer,
    this.extraMinute,
  });

  final String id;
  final String matchId;
  final MatchEventType type;
  final Team team;
  final String? player;
  final String? relatedPlayer;
  final int minute;
  final int? extraMinute;
  final DateTime timestamp;

  @override
  List<Object?> get props => [
    id,
    matchId,
    type,
    team,
    player,
    relatedPlayer,
    minute,
    extraMinute,
    timestamp,
  ];
}
