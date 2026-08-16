import '../../../../core/config/app_config.dart';
import '../../domain/models/football_match.dart';
import '../../domain/models/league.dart';
import '../../domain/models/match_details.dart';
import '../../domain/providers/football_data_provider.dart';
import '../../domain/repositories/football_data_repository.dart';

class FootballDataRepositoryImpl implements FootballDataRepository {
  const FootballDataRepositoryImpl(this._provider);

  final FootballDataProvider _provider;

  @override
  Future<List<League>> getEnabledLeagues() async =>
      (await _provider.getLeagues())
          .where((league) => league.isEnabled)
          .toList()
        ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));

  @override
  Future<List<FootballMatch>> getMatches({
    required League league,
    required DateTime from,
    required DateTime to,
  }) => _provider.getMatches(
    league: league,
    season: AppConfig.footballApiSeason,
    from: from,
    to: to,
  );

  @override
  Future<MatchDetails> getMatchDetails(String providerMatchId) =>
      _provider.getMatchDetails(providerMatchId);
}
