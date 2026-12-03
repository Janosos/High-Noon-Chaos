/// Lightweight cross-platform HTTP response used by [SupabaseRankingService].
class SupabaseHttpResponse {
  const SupabaseHttpResponse({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;

  bool get isOk => statusCode >= 200 && statusCode < 300;
}

/// Pluggable HTTP + local environment transport (Web `fetch`, IO `HttpClient`,
/// or deterministic in-memory mock in `flutter test`).
abstract class SupabaseHttpTransport {
  String? get sameOriginApiBase;

  Map<String, String> readLocalPublicEnv();

  Future<SupabaseHttpResponse> send({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    String? body,
  });
}

SupabaseHttpTransport createPlatformHttpTransport() => _NoopHttpTransport();

class _NoopHttpTransport implements SupabaseHttpTransport {
  @override
  String? get sameOriginApiBase => null;

  @override
  Map<String, String> readLocalPublicEnv() => const <String, String>{};

  @override
  Future<SupabaseHttpResponse> send({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    String? body,
  }) async {
    return const SupabaseHttpResponse(
      statusCode: 503,
      body: '{"error":"Red no disponible en este entorno."}',
    );
  }
}
