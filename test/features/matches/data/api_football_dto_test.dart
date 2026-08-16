import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/match_room/domain/models/match_event.dart';
import 'package:soccer_chat/features/matches/data/dtos/api_football_event_dto.dart';
import 'package:soccer_chat/features/matches/data/dtos/api_football_match_dto.dart';
import 'package:soccer_chat/features/matches/domain/models/football_match.dart';

void main() {
  group('ApiFootballMatchDto', () {
    test('maps a live API fixture into the domain model', () {
      final dto = ApiFootballMatchDto.tryParse({
        'fixture': {
          'id': 123,
          'date': '2026-08-11T20:00:00+03:00',
          'status': {'short': '2H', 'elapsed': 67},
        },
        'league': {'id': 203},
        'teams': {
          'home': {'id': 1, 'name': 'Ev Sahibi', 'logo': 'home.png'},
          'away': {'id': 2, 'name': 'Deplasman', 'logo': 'away.png'},
        },
        'goals': {'home': 2, 'away': 1},
      });

      final match = dto!.toDomain(leagueId: 'super-lig');
      expect(match.status, MatchStatus.secondHalf);
      expect(match.isLive, isTrue);
      expect(match.homeTeam.name, 'Ev Sahibi');
      expect(match.homeScore, 2);
    });

    test('returns null for an incomplete payload', () {
      expect(ApiFootballMatchDto.tryParse({'fixture': {}}), isNull);
    });
  });

  test('maps API event details to supported event types', () {
    final dto = ApiFootballEventDto.tryParse({
      'time': {'elapsed': 42, 'extra': 2},
      'team': {'id': 1, 'name': 'Takım', 'logo': ''},
      'player': {'name': 'Oyuncu'},
      'assist': {'name': 'Asist'},
      'type': 'Goal',
      'detail': 'Penalty',
    });

    final event = dto!.toDomain(
      matchId: '123',
      kickoffTime: DateTime.utc(2026, 8, 11, 17),
      index: 0,
    );
    expect(event!.type, MatchEventType.penalty);
    expect(event.extraMinute, 2);
    expect(event.player, 'Oyuncu');
  });

  test('ignores unsupported provider event types', () {
    final dto = ApiFootballEventDto.tryParse({
      'time': {'elapsed': 12},
      'team': {'id': 1, 'name': 'Takım', 'logo': ''},
      'player': {'name': 'Oyuncu'},
      'type': 'Unknown',
      'detail': 'Unknown',
    });

    final event = dto!.toDomain(
      matchId: '123',
      kickoffTime: DateTime.utc(2026, 8, 11, 17),
      index: 0,
    );
    expect(event, isNull);
  });
}
