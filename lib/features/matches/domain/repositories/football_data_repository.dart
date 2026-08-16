import '../models/football_match.dart';
import '../models/league.dart';
import '../models/match_details.dart';

abstract interface class FootballDataRepository {
  Future<List<League>> getEnabledLeagues();
  Future<List<FootballMatch>> getMatches({
    required League league,
    required DateTime from,
    required DateTime to,
  });
  Future<MatchDetails> getMatchDetails(String providerMatchId);
}
