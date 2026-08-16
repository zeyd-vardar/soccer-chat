import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';

abstract final class AuthErrorMapper {
  static AppException map(Object error) {
    if (error is AppException) return error;
    if (error is SocketException ||
        error is http.ClientException ||
        error is AuthRetryableFetchException) {
      return const AppException(
        'İnternet bağlantısı bulunamadı. Bağlantınızı kontrol edin.',
      );
    }
    if (error is AuthException) {
      final message = error.message.toLowerCase();
      if (message.contains('invalid login credentials')) {
        return const AppException('Hatalı e-posta veya şifre.');
      }
      if (message.contains('email not confirmed')) {
        return const AppException(
          'Giriş yapmadan önce e-posta adresinizi doğrulayın.',
        );
      }
      if (message.contains('already registered') ||
          message.contains('user already exists') ||
          message.contains('email address is already') ||
          message.contains('username_already_exists')) {
        return const AppException('Bu e-posta zaten kayıtlı.');
      }
      if (message.contains('valid email') ||
          message.contains('email address is invalid')) {
        return const AppException('Geçerli bir e-posta adresi girin.');
      }
      if (error is AuthWeakPasswordException ||
          message.contains('password should be') ||
          message.contains('weak password')) {
        return const AppException(
          'Şifre güvenlik gereksinimlerini karşılamıyor.',
        );
      }
      if (message.contains('rate limit')) {
        return const AppException(
          'Çok fazla deneme yapıldı. Lütfen biraz bekleyin.',
        );
      }
      if (message.contains('token') || message.contains('otp')) {
        return const AppException(
          'Doğrulama kodu geçersiz veya süresi dolmuş.',
        );
      }
      return AppException(
        'Kimlik doğrulama işlemi tamamlanamadı.',
        cause: error,
      );
    }
    if (error is PostgrestException && error.code == '23505') {
      return const AppException('Bu kullanıcı adı zaten kullanılıyor.');
    }
    return AppException(
      'Beklenmeyen bir hata oluştu. Lütfen tekrar deneyin.',
      cause: error,
    );
  }
}
