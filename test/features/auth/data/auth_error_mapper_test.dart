import 'package:flutter_test/flutter_test.dart';
import 'package:soccer_chat/features/auth/data/repositories/auth_error_mapper.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test('maps invalid credentials to a Turkish user-facing error', () {
    final error = AuthErrorMapper.map(
      const AuthApiException('Invalid login credentials', statusCode: '400'),
    );

    expect(error.message, 'Hatalı e-posta veya şifre.');
  });

  test('maps an unconfirmed email error', () {
    final error = AuthErrorMapper.map(
      const AuthApiException('Email not confirmed', statusCode: '400'),
    );

    expect(error.message, 'Giriş yapmadan önce e-posta adresinizi doğrulayın.');
  });

  test('maps retryable fetch failures as network errors', () {
    final error = AuthErrorMapper.map(AuthRetryableFetchException());

    expect(
      error.message,
      'İnternet bağlantısı bulunamadı. Bağlantınızı kontrol edin.',
    );
  });
}
