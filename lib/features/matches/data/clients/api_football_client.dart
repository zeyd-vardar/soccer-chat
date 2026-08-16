import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/errors/app_exception.dart';
import 'football_api_client.dart';

/// Direct API-Sports client for isolated development only. Production mobile
/// wiring uses [SupabaseFootballProxyClient] so provider secrets stay server-side.
class ApiFootballClient implements FootballApiClient {
  ApiFootballClient({
    required String baseUrl,
    required this.apiKey,
    http.Client? client,
  }) : _baseUri = Uri.parse(baseUrl),
       _client = client ?? http.Client();

  final Uri _baseUri;
  final String apiKey;
  final http.Client _client;

  @override
  Future<List<dynamic>> getResponse(
    String path, {
    Map<String, String> query = const {},
  }) async {
    try {
      final uri = _baseUri.resolve(path).replace(queryParameters: query);
      final response = await _client
          .get(uri, headers: {'x-apisports-key': apiKey})
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AppException(
          'Futbol servisi şu anda yanıt vermiyor (${response.statusCode}).',
        );
      }
      final body = jsonDecode(response.body) as Map<String, dynamic>;
      final errors = body['errors'];
      if (errors is Map && errors.isNotEmpty ||
          errors is List && errors.isNotEmpty) {
        throw const AppException(
          'Futbol servisi isteği kabul etmedi. API ayarlarını kontrol edin.',
        );
      }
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
