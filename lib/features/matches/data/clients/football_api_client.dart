abstract interface class FootballApiClient {
  Future<List<dynamic>> getResponse(
    String path, {
    Map<String, String> query = const {},
  });
}
