import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/demo/domain/demo_league_fixtures.dart';
import 'package:soccer_chat/features/matches/domain/models/football_match.dart';
import 'package:soccer_chat/features/matches/domain/models/league_catalog.dart';

void main() {
  test('every enabled league has at least one isolated demo fixture', () {
    expect(LeagueCatalog.enabled, hasLength(11));

    for (final league in LeagueCatalog.enabled) {
      final fixtures = DemoLeagueFixtures.forLeague(league.id);
      expect(fixtures, isNotEmpty, reason: '${league.name} has no demo match');
      expect(fixtures.every((match) => match.leagueId == league.id), isTrue);
    }
  });

  test('demo catalog covers live, scheduled and finished states', () {
    final statuses = DemoLeagueFixtures.all().map((match) => match.status);

    expect(
      statuses.any(
        (status) =>
            status == MatchStatus.firstHalf ||
            status == MatchStatus.halftime ||
            status == MatchStatus.secondHalf,
      ),
      isTrue,
    );
    expect(statuses, contains(MatchStatus.scheduled));
    expect(statuses, contains(MatchStatus.finished));
  });

  test('demo match ids are unique for navigation and deduplication', () {
    final ids = DemoLeagueFixtures.all()
        .map((match) => match.providerMatchId)
        .toList();

    expect(ids.toSet(), hasLength(ids.length));
  });
}
