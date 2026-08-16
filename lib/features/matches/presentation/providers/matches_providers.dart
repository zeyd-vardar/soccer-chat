import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../../../core/utils/app_lifecycle_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/clients/supabase_football_proxy_client.dart';
import '../../data/providers/api_football_provider.dart';
import '../../data/providers/mock_football_data_provider.dart';
import '../../data/repositories/football_data_repository_impl.dart';
import '../../domain/models/football_match.dart';
import '../../domain/models/league.dart';
import '../../../demo/domain/demo_league_fixtures.dart';
import '../../domain/models/match_details.dart';
import '../../domain/providers/football_data_provider.dart';
import '../../domain/repositories/football_data_repository.dart';
import '../controllers/match_controller.dart';

final footballDataProvider = Provider<FootballDataProvider>((ref) {
  if (AppConfig.useMockFootballData || !AppConfig.isSupabaseConfigured) {
    return MockFootballDataProvider();
  }
  return ApiFootballProvider(
    SupabaseFootballProxyClient(Supabase.instance.client),
  );
});

final footballDataRepositoryProvider = Provider<FootballDataRepository>(
  (ref) => FootballDataRepositoryImpl(ref.watch(footballDataProvider)),
);

final appLifecycleServiceProvider = Provider<AppLifecycleService>((ref) {
  final service = AppLifecycleService();
  ref.onDispose(service.dispose);
  return service;
});

final matchControllerProvider = Provider<MatchController>(
  (ref) => MatchController(
    ref.watch(footballDataRepositoryProvider),
    ref.watch(appLifecycleServiceProvider),
  ),
);

final enabledLeaguesProvider = FutureProvider<List<League>>(
  (ref) => ref.watch(footballDataRepositoryProvider).getEnabledLeagues(),
);

final superLigMatchesProvider = FutureProvider<List<FootballMatch>>((
  ref,
) async {
  final leagues = await ref.watch(enabledLeaguesProvider.future);
  final league = leagues.where((item) => item.id == 'super-lig').firstOrNull;
  if (league == null) {
    throw const AppException('Süper Lig şu anda kullanılamıyor.');
  }
  return ref.watch(matchControllerProvider).getMatches(league);
});

final leagueMatchesProvider = FutureProvider.autoDispose
    .family<List<FootballMatch>, String>((ref, leagueId) async {
      final leagues = await ref.watch(enabledLeaguesProvider.future);
      final league = leagues.where((item) => item.id == leagueId).firstOrNull;
      if (league == null) {
        throw const AppException('Lig şu anda kullanılamıyor.');
      }
      var matches = <FootballMatch>[];
      Object? providerError;
      try {
        matches = await ref.watch(matchControllerProvider).getMatches(league);
      } on Object catch (error) {
        providerError = error;
      }
      final demoMatches = AppConfig.sampleDataEnabled
          ? DemoLeagueFixtures.forLeague(leagueId)
          : const <FootballMatch>[];
      if (providerError != null && demoMatches.isEmpty) throw providerError;
      final byId = <String, FootballMatch>{
        for (final match in matches) match.providerMatchId: match,
        for (final match in demoMatches) match.providerMatchId: match,
      };
      return byId.values.toList()
        ..sort((a, b) => a.kickoffTime.compareTo(b.kickoffTime));
    });

final searchableMatchesProvider = FutureProvider<List<FootballMatch>>((
  ref,
) async {
  final result = <FootballMatch>[];
  try {
    result.addAll(await ref.watch(superLigMatchesProvider.future));
  } on Object {
    // League search remains available when football data is offline.
  }
  if (AppConfig.sampleDataEnabled) result.addAll(DemoLeagueFixtures.all());
  final byId = <String, FootballMatch>{
    for (final match in result) match.providerMatchId: match,
  };
  return byId.values.toList();
});

final matchDetailsProvider = StreamProvider.autoDispose
    .family<MatchDetails, String>((ref, providerMatchId) {
      var cancelled = false;
      final cancelCompleter = Completer<void>();
      ref.onDispose(() {
        cancelled = true;
        if (!cancelCompleter.isCompleted) cancelCompleter.complete();
      });
      return ref
          .watch(matchControllerProvider)
          .watchMatch(
            providerMatchId,
            isCancelled: () => cancelled,
            cancelSignal: cancelCompleter.future,
          );
    });
