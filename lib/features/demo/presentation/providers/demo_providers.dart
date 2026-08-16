import 'package:flutter_riverpod/legacy.dart';

import '../../../../core/config/app_config.dart';
import '../../application/demo_match_engine.dart';
import '../../domain/demo_league_fixtures.dart';

final demoMatchEngineProvider = ChangeNotifierProvider.autoDispose
    .family<DemoMatchEngine, String>((ref, matchId) {
      return DemoMatchEngine(
        tickDuration: AppConfig.demoMatchTickDuration,
        initialMatch: DemoLeagueFixtures.byId(matchId),
      );
    });

final demoNotificationTypesProvider = StateProvider<Set<String>>(
  (ref) => {'goal', 'yellowCard', 'redCard', 'substitution'},
);
