import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/demo/application/demo_match_engine.dart';
import 'package:soccer_chat/features/match_room/domain/models/match_event.dart';
import 'package:soccer_chat/features/matches/domain/models/football_match.dart';

void main() {
  group('DemoMatchEngine', () {
    late DemoMatchEngine engine;

    setUp(() {
      engine = DemoMatchEngine(
        tickDuration: const Duration(milliseconds: 10),
        now: DateTime.utc(2026, 8, 16, 20),
      );
    });

    tearDown(() => engine.dispose());

    test('timer advances the demo minute and pause stops it', () async {
      engine.start();
      await Future<void>.delayed(const Duration(milliseconds: 35));
      engine.pause();
      final pausedMinute = engine.details.match.minute!;

      expect(pausedMinute, greaterThan(55));
      await Future<void>.delayed(const Duration(milliseconds: 25));
      expect(engine.details.match.minute, pausedMinute);
    });

    test('restart restores the initial score, minute and events', () {
      engine.addGoal();
      engine.advanceFiveMinutes();

      engine.restart();

      expect(engine.details.match.minute, 55);
      expect(engine.details.match.homeScore, 1);
      expect(engine.details.match.awayScore, 1);
      expect(engine.details.events, hasLength(3));
      expect(engine.isRunning, isFalse);
    });

    test('goal changes score while yellow card does not', () {
      engine.addGoal();
      expect(engine.details.match.homeScore, 2);

      engine.addYellowCard();
      expect(engine.details.match.homeScore, 2);
      expect(engine.details.match.awayScore, 1);
    });

    test('red card and substitution events are produced', () {
      engine.addRedCard();
      engine.addSubstitution();

      expect(
        engine.details.events.any(
          (event) => event.type == MatchEventType.redCard,
        ),
        isTrue,
      );
      expect(
        engine.details.events.any(
          (event) => event.type == MatchEventType.substitution,
        ),
        isTrue,
      );
    });

    test('fulltime stops the timer', () async {
      engine.start();
      engine.finish();
      final minute = engine.details.match.minute;

      await Future<void>.delayed(const Duration(milliseconds: 25));

      expect(engine.details.match.status, MatchStatus.finished);
      expect(engine.details.match.minute, minute);
      expect(engine.isRunning, isFalse);
    });

    test('deterministic scheduled event is not emitted twice', () {
      engine.advanceFiveMinutes();

      final yellowEvents = engine.details.events.where(
        (event) => event.id == 'demo-yellowCard-58',
      );
      expect(yellowEvents, hasLength(1));
    });
  });
}
