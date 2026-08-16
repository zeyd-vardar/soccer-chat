import 'package:equatable/equatable.dart';

enum MatchNotificationType {
  goal,
  yellowCard,
  redCard,
  substitution,
  matchStart,
  halftime,
  fulltime,
}

class NotificationPreference extends Equatable {
  const NotificationPreference({
    required this.matchId,
    this.id,
    this.goalEnabled = false,
    this.yellowCardEnabled = false,
    this.redCardEnabled = false,
    this.substitutionEnabled = false,
    this.matchStartEnabled = false,
    this.halftimeEnabled = false,
    this.fulltimeEnabled = false,
  });

  final String? id;
  final String matchId;
  final bool goalEnabled;
  final bool yellowCardEnabled;
  final bool redCardEnabled;
  final bool substitutionEnabled;
  final bool matchStartEnabled;
  final bool halftimeEnabled;
  final bool fulltimeEnabled;

  bool get anyEnabled =>
      goalEnabled ||
      yellowCardEnabled ||
      redCardEnabled ||
      substitutionEnabled ||
      matchStartEnabled ||
      halftimeEnabled ||
      fulltimeEnabled;

  bool isEnabled(MatchNotificationType type) => switch (type) {
    MatchNotificationType.goal => goalEnabled,
    MatchNotificationType.yellowCard => yellowCardEnabled,
    MatchNotificationType.redCard => redCardEnabled,
    MatchNotificationType.substitution => substitutionEnabled,
    MatchNotificationType.matchStart => matchStartEnabled,
    MatchNotificationType.halftime => halftimeEnabled,
    MatchNotificationType.fulltime => fulltimeEnabled,
  };

  NotificationPreference setEnabled(MatchNotificationType type, bool value) =>
      NotificationPreference(
        id: id,
        matchId: matchId,
        goalEnabled: type == MatchNotificationType.goal ? value : goalEnabled,
        yellowCardEnabled: type == MatchNotificationType.yellowCard
            ? value
            : yellowCardEnabled,
        redCardEnabled: type == MatchNotificationType.redCard
            ? value
            : redCardEnabled,
        substitutionEnabled: type == MatchNotificationType.substitution
            ? value
            : substitutionEnabled,
        matchStartEnabled: type == MatchNotificationType.matchStart
            ? value
            : matchStartEnabled,
        halftimeEnabled: type == MatchNotificationType.halftime
            ? value
            : halftimeEnabled,
        fulltimeEnabled: type == MatchNotificationType.fulltime
            ? value
            : fulltimeEnabled,
      );

  @override
  List<Object?> get props => [
    id,
    matchId,
    goalEnabled,
    yellowCardEnabled,
    redCardEnabled,
    substitutionEnabled,
    matchStartEnabled,
    halftimeEnabled,
    fulltimeEnabled,
  ];
}
