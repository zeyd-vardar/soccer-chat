import '../../../../core/errors/app_exception.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/registration_outcome.dart';
import '../../domain/repositories/auth_repository.dart';

class UnavailableAuthRepository implements AuthRepository {
  static const _error = AppException(
    'Supabase henüz yapılandırılmamış. .env dosyasındaki bağlantı bilgilerini ekleyin.',
  );

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(null);

  @override
  AppUser? get currentUser => null;

  @override
  Future<void> sendPhoneOtp(String phoneNumber) => Future.error(_error);

  @override
  Future<void> signInWithApple() => Future.error(_error);

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) => Future.error(_error);

  @override
  Future<void> signInWithGoogle() => Future.error(_error);

  @override
  Future<void> signOut() async {}

  @override
  Future<RegistrationOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String username,
  }) => Future.error(_error);

  @override
  Future<void> verifyPhoneOtp({
    required String phoneNumber,
    required String token,
  }) => Future.error(_error);
}
