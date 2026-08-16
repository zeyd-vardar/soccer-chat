import '../../../match_room/domain/models/match_event.dart';
import '../models/football_match.dart';
import '../models/league.dart';
import '../models/match_details.dart';

/// External football vendors implement this boundary. Vendor payloads must be
/// converted to domain models before crossing it.
abstract interface class FootballDataProvider {
  Future<List<League>> getLeagues();
  Future<List<FootballMatch>> getMatches({
    required League league,
    required int season,
    required DateTime from,
    required DateTime to,
  });
  Future<MatchDetails> getMatchDetails(String providerMatchId);
  Future<List<MatchEvent>> getMatchEvents(String providerMatchId);
}
