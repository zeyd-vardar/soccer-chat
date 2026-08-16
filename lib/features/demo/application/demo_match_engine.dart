import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../match_room/domain/models/match_event.dart';
import '../../matches/domain/models/football_match.dart';
import '../../matches/domain/models/match_details.dart';
import '../../matches/domain/models/team.dart';
import '../domain/demo_match_fixture.dart';

class DemoMatchEngine extends ChangeNotifier {
  DemoMatchEngine({
    required this.tickDuration,
    DateTime? now,
    FootballMatch? initialMatch,
  }) : _initialDetails = _buildInitialDetails(initialMatch, now),
       _details = _buildInitialDetails(initialMatch, now);

  final Duration tickDuration;
  final MatchDetails _initialDetails;
  Timer? _timer;
  MatchDetails _details;
  bool _isRunning = false;
  int _manualEventSequence = 0;
  String? _latestEventId;

  MatchDetails get details => _details;
  bool get isRunning => _isRunning;
  bool get isFinished => _details.match.status == MatchStatus.finished;
  String? get latestEventId => _latestEventId;

  static MatchDetails _buildInitialDetails(
    FootballMatch? initialMatch,
    DateTime? now,
  ) {
    final fallback = DemoMatchFixture.initialDetails(now: now);
    if (initialMatch == null) return fallback;
    return MatchDetails(
      match: initialMatch,
      events: initialMatch.providerMatchId == DemoMatchFixture.matchId
          ? fallback.events
          : const [],
    );
  }

  void start() {
    if (_isRunning || isFinished) return;
    _isRunning = true;
    _timer = Timer.periodic(tickDuration, (_) => advanceMinute());
    notifyListeners();
  }

  void pause() {
    if (!_isRunning) return;
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    notifyListeners();
  }

  void restart() {
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    _manualEventSequence = 0;
    _latestEventId = null;
    _details = _initialDetails;
    notifyListeners();
  }

  void advanceMinute() {
    if (isFinished) return;
    final nextMinute = (_details.match.minute ?? 55) + 1;
    _details = MatchDetails(
      match: _details.match.copyWith(minute: nextMinute),
      events: _details.events,
    );
    _applyScheduledEvent(nextMinute);
    notifyListeners();
  }

  void advanceFiveMinutes() {
    for (var index = 0; index < 5 && !isFinished; index++) {
      advanceMinute();
    }
  }

  void addGoal({Team? team}) => _addEvent(
    MatchEventType.goal,
    team ?? _details.match.homeTeam,
    player: 'Demo Oyuncu',
  );

  void addYellowCard({Team? team}) => _addEvent(
    MatchEventType.yellowCard,
    team ?? _details.match.awayTeam,
    player: 'Demo Oyuncu',
  );

  void addRedCard({Team? team}) => _addEvent(
    MatchEventType.redCard,
    team ?? _details.match.awayTeam,
    player: 'Demo Oyuncu',
  );

  void addSubstitution({Team? team}) => _addEvent(
    MatchEventType.substitution,
    team ?? _details.match.homeTeam,
    player: 'Çıkan Oyuncu',
    relatedPlayer: 'Giren Oyuncu',
  );

  void finish() {
    if (isFinished) return;
    final minute = (_details.match.minute ?? 90).clamp(90, 94).toInt();
    _addEvent(
      MatchEventType.fulltime,
      _details.match.homeTeam,
      minute: minute,
      extraMinute: minute > 90 ? minute - 90 : null,
    );
    _details = MatchDetails(
      match: _details.match.copyWith(
        status: MatchStatus.finished,
        minute: minute,
      ),
      events: _details.events,
    );
    _timer?.cancel();
    _timer = null;
    _isRunning = false;
    notifyListeners();
  }

  void _applyScheduledEvent(int minute) {
    switch (minute) {
      case 58:
        _addEvent(
          MatchEventType.yellowCard,
          _details.match.awayTeam,
          player: 'K. Ayhan',
          notify: false,
        );
        return;
      case 63:
        _addEvent(
          MatchEventType.substitution,
          _details.match.homeTeam,
          player: 'E. Destan',
          relatedPlayer: 'U. Bozok',
          notify: false,
        );
        return;
      case 67:
        _addEvent(
          MatchEventType.goal,
          _details.match.homeTeam,
          player: 'E. Bardhi',
          notify: false,
        );
        return;
      case 74:
        _addEvent(
          MatchEventType.yellowCard,
          _details.match.homeTeam,
          player: 'B. Mendy',
          notify: false,
        );
        return;
      case 81:
        _addEvent(
          MatchEventType.redCard,
          _details.match.awayTeam,
          player: 'D. Sánchez',
          notify: false,
        );
        return;
      case 85:
        _addEvent(
          MatchEventType.varReview,
          _details.match.homeTeam,
          player: 'VAR incelemesi',
          notify: false,
        );
        return;
      case 88:
        _addEvent(
          MatchEventType.goal,
          _details.match.awayTeam,
          player: 'M. Icardi',
          notify: false,
        );
        return;
      case 94:
        finish();
        return;
    }
  }

  void _addEvent(
    MatchEventType type,
    Team team, {
    String? player,
    String? relatedPlayer,
    int? minute,
    int? extraMinute,
    bool notify = true,
  }) {
    final eventMinute = minute ?? _details.match.minute ?? 55;
    final scheduledId = 'demo-${type.name}-$eventMinute';
    final id = notify ? '$scheduledId-${++_manualEventSequence}' : scheduledId;
    if (_details.events.any((event) => event.id == id)) return;
    var match = _details.match;
    if (type == MatchEventType.goal) {
      match = team.id == match.homeTeam.id
          ? match.copyWith(homeScore: (match.homeScore ?? 0) + 1)
          : match.copyWith(awayScore: (match.awayScore ?? 0) + 1);
    }
    final event = MatchEvent(
      id: id,
      matchId: match.providerMatchId,
      type: type,
      team: team,
      player: player,
      relatedPlayer: relatedPlayer,
      minute: eventMinute > 90 ? 90 : eventMinute,
      extraMinute: extraMinute ?? (eventMinute > 90 ? eventMinute - 90 : null),
      timestamp: match.kickoffTime.add(Duration(minutes: eventMinute)),
    );
    _details = MatchDetails(match: match, events: [event, ..._details.events]);
    _latestEventId = event.id;
    if (notify) notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
