import 'dart:async';
import 'dart:developer';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../domain/models/app_user.dart';
import '../../domain/models/registration_outcome.dart';
import '../../domain/repositories/auth_repository.dart';
import '../models/profile_model.dart';
import 'auth_error_mapper.dart';

class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;
  AppUser? _currentUser;

  @override
  AppUser? get currentUser => _currentUser;

  @override
  Stream<AppUser?> get authStateChanges async* {
    yield await _profileFor(_client.auth.currentUser);
    await for (final state in _client.auth.onAuthStateChange) {
      yield await _profileFor(state.session?.user);
    }
  }

  Future<AppUser?> _profileFor(User? authUser) async {
    if (authUser == null) {
      _currentUser = null;
      return null;
    }
    Object? lastError;
    StackTrace? lastStackTrace;
    for (var attempt = 0; attempt < 3; attempt++) {
      try {
        final json = await _client
            .from('profiles')
            .select(
              'id, username, display_name, avatar_url, '
              'subscription_tier, favorite_team_id',
            )
            .eq('id', authUser.id)
            .single();
        _currentUser = ProfileModel.fromJson(
          json,
        ).toDomain(email: authUser.email, phoneNumber: authUser.phone);
        return _currentUser;
      } on Object catch (error, stackTrace) {
        lastError = error;
        lastStackTrace = stackTrace;
        final profileNotReady =
            error is PostgrestException && error.code == 'PGRST116';
        if (!profileNotReady || attempt == 2) break;
        await Future<void>.delayed(const Duration(milliseconds: 150));
      }
    }

    _logTechnicalError('profile_fetch', lastError!, lastStackTrace!);
    _currentUser = _fallbackUser(authUser);
    return _currentUser;
  }

  AppUser _fallbackUser(User authUser) {
    final metadata = authUser.userMetadata ?? const <String, dynamic>{};
    final fallbackUsername =
        metadata['username'] as String? ??
        'user_${authUser.id.substring(0, 8)}';
    return AppUser(
      id: authUser.id,
      username: fallbackUsername,
      displayName:
          metadata['display_name'] as String? ??
          metadata['full_name'] as String? ??
          fallbackUsername,
      email: authUser.email,
      phoneNumber: authUser.phone,
      avatarUrl: metadata['avatar_url'] as String?,
      subscriptionTier: SubscriptionTier.free,
    );
  }

  @override
  Future<void> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      await _client.auth.signInWithPassword(email: email, password: password);
    } on Object catch (error, stackTrace) {
      _logTechnicalError('email_sign_in', error, stackTrace);
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<RegistrationOutcome> signUpWithEmail({
    required String email,
    required String password,
    required String username,
  }) async {
    try {
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {'username': username, 'display_name': username},
        emailRedirectTo: AppConfig.authRedirectUrl,
      );
      return response.session == null
          ? RegistrationOutcome.emailConfirmationRequired
          : RegistrationOutcome.authenticated;
    } on Object catch (error, stackTrace) {
      _logTechnicalError('email_sign_up', error, stackTrace);
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<void> signInWithGoogle() => _signInWithOAuth(OAuthProvider.google);

  @override
  Future<void> signInWithApple() => _signInWithOAuth(OAuthProvider.apple);

  Future<void> _signInWithOAuth(OAuthProvider provider) async {
    try {
      final launched = await _client.auth.signInWithOAuth(
        provider,
        redirectTo: AppConfig.authRedirectUrl,
      );
      if (!launched) throw Exception('OAuth browser could not be launched.');
    } on Object catch (error, stackTrace) {
      _logTechnicalError('oauth_sign_in', error, stackTrace);
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<void> sendPhoneOtp(String phoneNumber) async {
    try {
      await _client.auth.signInWithOtp(phone: phoneNumber);
    } on Object catch (error, stackTrace) {
      _logTechnicalError('phone_otp_send', error, stackTrace);
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<void> verifyPhoneOtp({
    required String phoneNumber,
    required String token,
  }) async {
    try {
      await _client.auth.verifyOTP(
        phone: phoneNumber,
        token: token,
        type: OtpType.sms,
      );
    } on Object catch (error, stackTrace) {
      _logTechnicalError('phone_otp_verify', error, stackTrace);
      throw AuthErrorMapper.map(error);
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _client.auth.signOut();
      _currentUser = null;
      try {
        await _client.removeAllChannels();
      } on Object catch (error, stackTrace) {
        _logTechnicalError('realtime_cleanup', error, stackTrace);
      }
    } on Object catch (error, stackTrace) {
      _logTechnicalError('sign_out', error, stackTrace);
      throw AuthErrorMapper.map(error);
    }
  }

  void _logTechnicalError(
    String operation,
    Object error,
    StackTrace stackTrace,
  ) {
    if (!kDebugMode) return;
    log(
      'Supabase auth operation failed: $operation',
      name: 'soccer_chat.auth',
      error: error,
      stackTrace: stackTrace,
    );
  }
}
