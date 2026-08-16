import '../models/app_user.dart';
import '../models/registration_outcome.dart';

abstract interface class AuthRepository {
  Stream<AppUser?> get authStateChanges;
  AppUser? get currentUser;

  Future<void> signInWithEmail({
    required String email,
    required String password,
  });

  Future<RegistrationOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String username,
  });

  Future<void> signInWithGoogle();
  Future<void> signInWithApple();
  Future<void> sendPhoneOtp(String phoneNumber);
  Future<void> verifyPhoneOtp({
    required String phoneNumber,
    required String token,
  });
  Future<void> signOut();
}
