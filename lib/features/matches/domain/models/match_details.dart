import 'package:equatable/equatable.dart';

import '../../../match_room/domain/models/match_event.dart';
import 'football_match.dart';

class MatchDetails extends Equatable {
  const MatchDetails({required this.match, required this.events});

  final FootballMatch match;
  final List<MatchEvent> events;

  @override
  List<Object?> get props => [match, events];
}
