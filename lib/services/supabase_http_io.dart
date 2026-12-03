import 'dart:convert';
import 'dart:io';

import 'supabase_http_stub.dart';

export 'supabase_http_stub.dart'
    show SupabaseHttpResponse, SupabaseHttpTransport;

SupabaseHttpTransport createPlatformHttpTransport() => _IoHttpTransport();

class _IoHttpTransport implements SupabaseHttpTransport {
  static const Set<String> _allowedPublicKeys = <String>{
    'NEXT_PUBLIC_SUPABASE_URL',
    'SUPABASE_URL',
    'NEXT_PUBLIC_SUPABASE_ANON_KEY',
    'SUPABASE_ANON_KEY',
    'NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY',
    'SUPABASE_PUBLISHABLE_KEY',
    'VERCEL_URL',
  };

  @override
  String? get sameOriginApiBase {
    final env = readLocalPublicEnv();
    final vercelHost = env['VERCEL_URL'];
    if (vercelHost != null &&
        vercelHost.isNotEmpty &&
        vercelHost != '[SENSITIVE]') {
      return vercelHost.startsWith('http')
          ? vercelHost
          : 'https://$vercelHost';
    }
    return null;
  }

  @override
  Map<String, String> readLocalPublicEnv() {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return const <String, String>{};
    }
    final result = <String, String>{};
    for (final key in _allowedPublicKeys) {
      final osVal = Platform.environment[key]?.trim();
      if (osVal != null && osVal.isNotEmpty && osVal != '[SENSITIVE]') {
        result[key] = osVal;
      }
    }
    try {
      final envFile = File('.env.local');
      if (envFile.existsSync()) {
        for (final line in envFile.readAsLinesSync()) {
          final trimmed = line.trim();
          if (trimmed.isEmpty || trimmed.startsWith('#')) {
            continue;
          }
          final eq = trimmed.indexOf('=');
          if (eq <= 0) {
            continue;
          }
          final key = trimmed.substring(0, eq).trim();
          if (!_allowedPublicKeys.contains(key) || result.containsKey(key)) {
            continue;
          }
          var val = trimmed.substring(eq + 1).trim();
          if ((val.startsWith('"') && val.endsWith('"')) ||
              (val.startsWith("'") && val.endsWith("'"))) {
            val = val.substring(1, val.length - 1);
          }
          if (val.isNotEmpty && val != '[SENSITIVE]') {
            result[key] = val;
          }
        }
      }
    } catch (_) {}
    return result;
  }

  @override
  Future<SupabaseHttpResponse> send({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    String? body,
  }) async {
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return const SupabaseHttpResponse(
        statusCode: 503,
        body: '{"error":"Modo de prueba sin red externa."}',
      );
    }

    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 12);
    try {
      final uri = Uri.parse(url);
      final req = await client.openUrl(method.toUpperCase(), uri);
      headers.forEach((k, v) {
        req.headers.set(k, v);
      });
      if (body != null && body.isNotEmpty) {
        final bytes = utf8.encode(body);
        req.contentLength = bytes.length;
        req.add(bytes);
      }
      final resp = await req.close().timeout(const Duration(seconds: 15));
      final text = await utf8.decodeStream(resp);
      return SupabaseHttpResponse(statusCode: resp.statusCode, body: text);
    } catch (e) {
      return SupabaseHttpResponse(
        statusCode: 503,
        body: jsonEncode(<String, String>{'error': e.toString()}),
      );
    } finally {
      client.close(force: true);
    }
  }
}
