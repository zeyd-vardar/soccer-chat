import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/app_exception.dart';
import '../../data/repositories/supabase_auth_repository.dart';
import '../../data/repositories/unavailable_auth_repository.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/registration_outcome.dart';
import '../../domain/repositories/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  if (!AppConfig.isSupabaseConfigured) return UnavailableAuthRepository();
  return SupabaseAuthRepository(Supabase.instance.client);
});

final authStateProvider = StreamProvider<AppUser?>((ref) {
  return ref.watch(authRepositoryProvider).authStateChanges;
});

final authControllerProvider =
    NotifierProvider<AuthController, AsyncValue<void>>(AuthController.new);

class AuthController extends Notifier<AsyncValue<void>> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  AsyncValue<void> build() => const AsyncData(null);

  Future<bool> _run(Future<void> Function() operation) async {
    state = const AsyncLoading();
    try {
      await operation();
      state = const AsyncData(null);
      return true;
    } catch (error, stackTrace) {
      state = AsyncError(
        error is AppException
            ? error
            : const AppException('Beklenmeyen bir hata oluştu.'),
        stackTrace,
      );
      return false;
    }
  }

  Future<bool> signInWithEmail(String email, String password) => _run(
    () => _repository.signInWithEmail(email: email.trim(), password: password),
  );

  Future<RegistrationOutcome?> register({
    required String email,
    required String password,
    required String username,
  }) async {
    state = const AsyncLoading();
    try {
      final outcome = await _repository.signUpWithEmail(
        email: email.trim(),
        password: password,
        username: username.trim().toLowerCase(),
      );
      state = const AsyncData(null);
      return outcome;
    } catch (error, stackTrace) {
      state = AsyncError(
        error is AppException
            ? error
            : const AppException('Beklenmeyen bir hata oluştu.'),
        stackTrace,
      );
      return null;
    }
  }

  Future<bool> signInWithGoogle() => _run(_repository.signInWithGoogle);
  Future<bool> signInWithApple() => _run(_repository.signInWithApple);
  Future<bool> sendPhoneOtp(String phone) =>
      _run(() => _repository.sendPhoneOtp(phone.trim()));
  Future<bool> verifyPhoneOtp(String phone, String token) => _run(
    () => _repository.verifyPhoneOtp(
      phoneNumber: phone.trim(),
      token: token.trim(),
    ),
  );
  Future<bool> signOut() => _run(_repository.signOut);
}
