import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/errors/app_exception.dart';
import 'football_api_client.dart';

class SupabaseFootballProxyClient implements FootballApiClient {
  const SupabaseFootballProxyClient(this._supabase);

  final SupabaseClient _supabase;

  @override
  Future<List<dynamic>> getResponse(
    String path, {
    Map<String, String> query = const {},
  }) async {
    final accessToken = _supabase.auth.currentSession?.accessToken;
    if (accessToken == null) {
      throw const AppException('Maç verileri için oturum açılmalı.');
    }
    try {
      final response = await _supabase.functions.invoke(
        'football-data',
        method: HttpMethod.get,
        queryParameters: {'endpoint': path, ...query},
        abortSignal: Future<void>.delayed(const Duration(seconds: 15)),
      );
      if (response.status < 200 || response.status >= 300) {
        throw const AppException('Maç veri servisine ulaşılamadı.');
      }
      final body = response.data as Map<String, dynamic>;
      return body['response'] as List<dynamic>? ?? const [];
    } on AppException {
      rethrow;
    } on Object catch (error) {
      throw AppException(
        'Maç bilgileri alınamadı. Bağlantınızı kontrol edin.',
        cause: error,
      );
    }
  }
}
