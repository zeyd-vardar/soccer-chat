import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:soccer_chat/app.dart';
import 'package:soccer_chat/features/auth/domain/models/app_user.dart';
import 'package:soccer_chat/features/auth/domain/models/registration_outcome.dart';
import 'package:soccer_chat/features/auth/domain/repositories/auth_repository.dart';
import 'package:soccer_chat/features/auth/presentation/providers/auth_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.loadFromString(
      envString:
          'SUPABASE_URL=\nSUPABASE_ANON_KEY=\nDEMO_MODE=true\n'
          'DEMO_MATCH_TICK_MILLISECONDS=3000',
    );
  });

  testWidgets('application routes unauthenticated user to login', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SoccerChatApp()));

    await tester.pumpAndSettle();
    expect(find.text('Tekrar hoş geldin'), findsOneWidget);
    expect(find.text('Google ile devam et'), findsOneWidget);
    expect(find.text('Apple ile devam et'), findsOneWidget);
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Misafir Olarak Devam Et'), findsOneWidget);
    expect(find.textContaining('Demo Giriş'), findsNothing);
  });

  testWidgets('application routes an authenticated session to home', (
    tester,
  ) async {
    final user = AppUser(
      id: 'user-id',
      username: 'test_user',
      displayName: 'Test User',
      email: 'test@example.com',
      subscriptionTier: SubscriptionTier.free,
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(_FakeAuthRepository(user)),
        ],
        child: const SoccerChatApp(),
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('LİGLER'), findsOneWidget);
    expect(find.byKey(const Key('home-search-field')), findsOneWidget);
    expect(find.text('Tekrar hoş geldin'), findsNothing);
  });

  testWidgets('guest opens Home, league and read-only Match Room', (
    tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: SoccerChatApp()));
    await tester.pumpAndSettle();

    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Misafir Olarak Devam Et'));
    await tester.pumpAndSettle();
    expect(find.text('Süper Lig'), findsWidgets);

    await tester.tap(find.text('Süper Lig').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trabzonspor').first);
    await tester.pumpAndSettle();
    expect(find.text('CANLI SOHBET'), findsOneWidget);
    expect(find.text('Trabzonspor'), findsOneWidget);
    expect(find.text('Galatasaray'), findsOneWidget);
    expect(find.byKey(const Key('guest-chat-composer')), findsOneWidget);
    expect(
      find.textContaining('Mesaj göndermek için giriş yapın'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Maç menüsünü aç'));
    await tester.pumpAndSettle();
    expect(find.text('Kadrolar'), findsOneWidget);
    expect(find.text('Fikstür'), findsOneWidget);
    expect(find.text('İstatistikler'), findsOneWidget);
    expect(find.textContaining('Demo'), findsNothing);
  });

  testWidgets('guest Team and Profile tabs show account CTAs', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: SoccerChatApp()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Misafir Olarak Devam Et'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Takımım'));
    await tester.pumpAndSettle();
    expect(
      find.text('Takımını seçmek için hesap oluşturmalısın.'),
      findsOneWidget,
    );
    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.text('Kayıt Ol'), findsOneWidget);

    await tester.tap(find.text('Profilim'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Misafir Kullanıcı'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsOneWidget);
  });
}

class _FakeAuthRepository implements AuthRepository {
  _FakeAuthRepository(this._user);

  final AppUser? _user;

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(_user);

  @override
  AppUser? get currentUser => _user;

  @override
  Future<void> sendPhoneOtp(String phoneNumber) async {}

  @override
  Future<void> signInWithApple() async {}

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {}

  @override
  Future<void> signInWithGoogle() async {}

  @override
  Future<void> signOut() async {}

  @override
  Future<RegistrationOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String username,
  }) async => RegistrationOutcome.authenticated;

  @override
  Future<void> verifyPhoneOtp({
    required String phoneNumber,
    required String token,
  }) async {}
}
