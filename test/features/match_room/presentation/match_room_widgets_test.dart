import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:soccer_chat/core/session/app_session.dart';
import 'package:soccer_chat/core/session/session_providers.dart';
import 'package:soccer_chat/features/auth/domain/models/app_user.dart';
import 'package:soccer_chat/features/demo/presentation/widgets/demo_chat_panel.dart';
import 'package:soccer_chat/features/demo/domain/demo_match_fixture.dart';
import 'package:soccer_chat/features/match_room/presentation/widgets/match_details_sheet.dart';
import 'package:soccer_chat/features/match_room/presentation/widgets/match_score_header.dart';
import 'package:soccer_chat/features/matches/domain/models/football_match.dart';
import 'package:soccer_chat/features/matches/domain/models/team.dart';

void main() {
  final match = FootballMatch(
    id: 'match-1',
    providerMatchId: 'match-1',
    leagueId: 'super-lig',
    status: MatchStatus.secondHalf,
    kickoffTime: DateTime.utc(2026, 8, 16, 17),
    homeTeam: const Team(id: 'home', name: 'Trabzonspor', logoUrl: ''),
    awayTeam: const Team(id: 'away', name: 'Galatasaray', logoUrl: ''),
    homeScore: 2,
    awayScore: 1,
    minute: 67,
  );

  testWidgets('score header is compact and menu button works', (tester) async {
    var menuPressed = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchScoreHeader(
            match: match,
            onMenuPressed: () => menuPressed = true,
          ),
        ),
      ),
    );

    expect(find.text('2  -  1'), findsOneWidget);
    expect(find.text('67\''), findsOneWidget);
    expect(find.text('CANLI'), findsOneWidget);
    await tester.tap(find.byTooltip('Maç menüsünü aç'));
    expect(menuPressed, isTrue);
  });

  testWidgets('details menu opens lineups, fixtures and statistics', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchDetailsSheet(match: match, events: const [], isDemo: true),
        ),
      ),
    );

    await tester.tap(find.text('Kadrolar'));
    await tester.pumpAndSettle();
    expect(find.text('Uğurcan Çakır'), findsOneWidget);
    await tester.tap(find.byTooltip('Maç detaylarına dön'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Fikstür'));
    await tester.pumpAndSettle();
    expect(find.text('Geçmiş'), findsOneWidget);
    await tester.tap(find.byTooltip('Maç detaylarına dön'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('İstatistikler'));
    await tester.pumpAndSettle();
    expect(find.text('Topa sahip olma'), findsOneWidget);
  });

  testWidgets('empty real statistics state does not crash', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchDetailsSheet(
            match: match,
            events: const [],
            isDemo: false,
          ),
        ),
      ),
    );
    await tester.tap(find.text('İstatistikler'));
    await tester.pumpAndSettle();
    expect(find.text('Canlı istatistik bulunamadı.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('demo messages render and cooldown disables only send', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appSessionProvider.overrideWithValue(
            const AppSession.authenticated(
              AppUser(
                id: 'user-id',
                username: 'test_user',
                displayName: 'Test User',
                subscriptionTier: SubscriptionTier.free,
              ),
            ),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(body: SizedBox(height: 700, child: DemoChatPanel())),
        ),
      ),
    );

    expect(find.text('Ahmet'), findsOneWidget);
    expect(find.text('Orta saha çok boş kalıyor.'), findsOneWidget);
    final firstMessage = DemoMatchFixture.chatMessages().first;
    final timeFinder = find.byKey(
      ValueKey('chat-message-time-${firstMessage.id}'),
    );
    expect(timeFinder, findsOneWidget);
    expect(tester.getTopRight(timeFinder).dx, greaterThan(700));
    expect(
      tester
          .widget<Text>(find.text('Orta saha çok boş kalıyor.'))
          .style
          ?.fontSize,
      15,
    );
    await tester.tap(find.byKey(const Key('chat-text-size-selector')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Büyük'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<Text>(find.text('Orta saha çok boş kalıyor.'))
          .style
          ?.fontSize,
      18,
    );
    await tester.enterText(find.byType(TextField), 'Yeni demo mesajı');
    await tester.tap(find.byTooltip('Mesaj gönder'));
    await tester.pump();

    expect(find.text('Yeni demo mesajı'), findsOneWidget);
    expect(find.textContaining('Tekrar gönderebilmek için'), findsOneWidget);
    final disabled = tester.widget<IconButton>(find.byType(IconButton));
    expect(disabled.onPressed, isNull);
    expect(
      tester.widget<TextField>(find.byType(TextField)).enabled,
      isNot(false),
    );

    await tester.pump(const Duration(seconds: 31));
    final enabled = tester.widget<IconButton>(find.byType(IconButton));
    expect(enabled.onPressed, isNotNull);
  });

  testWidgets('long team names do not overflow on a small screen', (
    tester,
  ) async {
    final longNameMatch = FootballMatch(
      id: 'long',
      providerMatchId: 'long',
      leagueId: 'league',
      status: MatchStatus.secondHalf,
      kickoffTime: DateTime.utc(2026),
      homeTeam: const Team(
        id: 'a',
        name: 'Çok Uzun Ev Sahibi Futbol Kulübü İsmi',
        logoUrl: '',
      ),
      awayTeam: const Team(
        id: 'b',
        name: 'Olağanüstü Uzun Deplasman Takımı İsmi',
        logoUrl: '',
      ),
      homeScore: 0,
      awayScore: 0,
      minute: 55,
    );
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchScoreHeader(match: longNameMatch, onMenuPressed: () {}),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
