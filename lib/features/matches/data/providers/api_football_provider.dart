import 'package:intl/intl.dart';

import '../../../match_room/domain/models/match_event.dart';
import '../../domain/models/football_match.dart';
import '../../domain/models/league.dart';
import '../../domain/models/league_catalog.dart';
import '../../domain/models/match_details.dart';
import '../../domain/providers/football_data_provider.dart';
import '../clients/football_api_client.dart';
import '../dtos/api_football_event_dto.dart';
import '../dtos/api_football_match_dto.dart';

class ApiFootballProvider implements FootballDataProvider {
  const ApiFootballProvider(this._client);

  final FootballApiClient _client;

  static const League superLig = League(
    id: 'super-lig',
    providerId: '203',
    name: 'Trendyol Süper Lig',
    country: 'Türkiye',
    logoUrl: 'https://media.api-sports.io/football/leagues/203.png',
    isEnabled: true,
  );

  @override
  Future<List<League>> getLeagues() async => LeagueCatalog.enabled;

  @override
  Future<List<FootballMatch>> getMatches({
    required League league,
    required int season,
    required DateTime from,
    required DateTime to,
  }) async {
    final response = await _client.getResponse(
      'fixtures',
      query: {
        'league': league.providerId,
        'season': season.toString(),
        'from': DateFormat('yyyy-MM-dd').format(from),
        'to': DateFormat('yyyy-MM-dd').format(to),
        'timezone': 'Europe/Istanbul',
      },
    );
    return response
        .whereType<Map<String, dynamic>>()
        .map(ApiFootballMatchDto.tryParse)
        .whereType<ApiFootballMatchDto>()
        .map((dto) => dto.toDomain(leagueId: league.id))
        .toList()
      ..sort((a, b) => a.kickoffTime.compareTo(b.kickoffTime));
  }

  @override
  Future<MatchDetails> getMatchDetails(String providerMatchId) async {
    final response = await _client.getResponse(
      'fixtures',
      query: {'id': providerMatchId},
    );
    final json = response.whereType<Map<String, dynamic>>().firstOrNull;
    final dto = json == null ? null : ApiFootballMatchDto.tryParse(json);
    if (dto == null) {
      throw StateError('Match payload is missing required fields.');
    }
    final match = dto.toDomain(
      leagueId:
          LeagueCatalog.byProviderId(dto.leagueProviderId)?.id ?? superLig.id,
    );
    final eventJson = json?['events'] as List<dynamic>? ?? const [];
    final events = _mapEvents(eventJson, match);
    return MatchDetails(match: match, events: events);
  }

  @override
  Future<List<MatchEvent>> getMatchEvents(String providerMatchId) async {
    final details = await getMatchDetails(providerMatchId);
    return details.events;
  }

  List<MatchEvent> _mapEvents(List<dynamic> data, FootballMatch match) {
    final result = <MatchEvent>[];
    for (var index = 0; index < data.length; index++) {
      final json = data[index];
      if (json is! Map<String, dynamic>) {
        continue;
      }
      final dto = ApiFootballEventDto.tryParse(json);
      if (dto != null) {
        final event = dto.toDomain(
          matchId: match.id,
          kickoffTime: match.kickoffTime,
          index: index,
        );
        if (event != null) result.add(event);
      }
    }
    return result.reversed.toList();
  }
}
