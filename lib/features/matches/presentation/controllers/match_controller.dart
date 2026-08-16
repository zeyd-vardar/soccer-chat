import 'dart:async';

import '../../../../core/config/app_config.dart';
import '../../../../core/utils/app_lifecycle_service.dart';
import '../../domain/models/football_match.dart';
import '../../domain/models/league.dart';
import '../../domain/models/match_details.dart';
import '../../domain/repositories/football_data_repository.dart';

class MatchController {
  const MatchController(this._repository, this._lifecycle);

  final FootballDataRepository _repository;
  final AppLifecycleService _lifecycle;

  Future<List<FootballMatch>> getMatches(League league) {
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day);
    return _repository.getMatches(
      league: league,
      from: from,
      to: from.add(const Duration(days: 14)),
    );
  }

  Stream<MatchDetails> watchMatch(
    String providerMatchId, {
    required bool Function() isCancelled,
    required Future<void> cancelSignal,
  }) async* {
    MatchDetails? latest;
    var consecutiveFailures = 0;
    while (true) {
      await Future.any([_lifecycle.waitUntilResumed(), cancelSignal]);
      if (isCancelled()) break;
      try {
        final details = await _repository.getMatchDetails(providerMatchId);
        latest = details;
        consecutiveFailures = 0;
        yield details;
        if (!details.match.isLive) break;
        await Future.any([
          Future<void>.delayed(
            Duration(seconds: AppConfig.liveMatchPollingSeconds),
          ),
          cancelSignal,
        ]);
        if (isCancelled()) break;
      } on Object {
        consecutiveFailures++;
        if (latest == null && consecutiveFailures >= 3) rethrow;
        final retrySeconds = (consecutiveFailures * 2).clamp(2, 15);
        await Future.any([
          Future<void>.delayed(Duration(seconds: retrySeconds)),
          cancelSignal,
        ]);
        if (isCancelled()) break;
      }
    }
  }
}
