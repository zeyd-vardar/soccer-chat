import '../../chat/domain/models/chat_message.dart';
import '../../match_room/domain/models/match_event.dart';
import '../../matches/domain/models/football_match.dart';
import '../../matches/domain/models/match_details.dart';
import '../../matches/domain/models/team.dart';

abstract final class DemoMatchFixture {
  static const matchId = '9900001';
  static const homeTeam = Team(
    id: 'demo-trabzonspor',
    name: 'Trabzonspor',
    logoUrl: '',
  );
  static const awayTeam = Team(
    id: 'demo-galatasaray',
    name: 'Galatasaray',
    logoUrl: '',
  );

  static FootballMatch initialMatch({DateTime? now}) => FootballMatch(
    id: matchId,
    providerMatchId: matchId,
    leagueId: 'super-lig',
    status: MatchStatus.secondHalf,
    kickoffTime: (now ?? DateTime.now()).subtract(const Duration(minutes: 55)),
    homeTeam: homeTeam,
    awayTeam: awayTeam,
    homeScore: 1,
    awayScore: 1,
    minute: 55,
  );

  static MatchDetails initialDetails({DateTime? now}) {
    final match = initialMatch(now: now);
    return MatchDetails(
      match: match,
      events: [
        MatchEvent(
          id: 'demo-halftime-45',
          matchId: matchId,
          type: MatchEventType.halftime,
          team: homeTeam,
          minute: 45,
          timestamp: match.kickoffTime.add(const Duration(minutes: 45)),
        ),
        MatchEvent(
          id: 'demo-goal-away-37',
          matchId: matchId,
          type: MatchEventType.goal,
          team: awayTeam,
          player: 'B. Yılmaz',
          minute: 37,
          timestamp: match.kickoffTime.add(const Duration(minutes: 37)),
        ),
        MatchEvent(
          id: 'demo-goal-home-21',
          matchId: matchId,
          type: MatchEventType.goal,
          team: homeTeam,
          player: 'E. Destan',
          minute: 21,
          timestamp: match.kickoffTime.add(const Duration(minutes: 21)),
        ),
      ],
    );
  }

  static List<ChatMessage> chatMessages({DateTime? now}) {
    final base = now ?? DateTime.now();
    return [
      ChatMessage(
        id: 'demo-chat-1',
        matchId: matchId,
        userId: 'demo-ahmet',
        username: 'Ahmet',
        content: 'Bu değişiklik daha erken gelmeliydi.',
        createdAt: base.subtract(const Duration(minutes: 3)),
      ),
      ChatMessage(
        id: 'demo-chat-2',
        matchId: matchId,
        userId: 'demo-mehmet',
        username: 'Mehmet',
        content: 'Orta saha çok boş kalıyor.',
        createdAt: base.subtract(const Duration(minutes: 2)),
      ),
      ChatMessage(
        id: 'demo-chat-3',
        matchId: matchId,
        userId: 'demo-burak',
        username: 'Burak',
        content: 'İkinci gol geliyor bence.',
        createdAt: base.subtract(const Duration(minutes: 1)),
      ),
    ];
  }
}
