import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'supabase_http_stub.dart';

export 'supabase_http_stub.dart'
    show SupabaseHttpResponse, SupabaseHttpTransport;

@JS('window.location')
external _JSLocation get _windowLocation;

@JS('fetch')
external JSPromise<_JSFetchResponse> _jsFetch(JSString url, JSObject init);

@JS('Object')
external JSFunction get _jsObjectCtor;

@JS('Reflect.construct')
external JSObject _reflectConstruct(JSFunction target, JSArray<JSAny?> args);

extension type _JSLocation._(JSObject _) implements JSObject {
  external String get origin;
}

extension type _JSFetchResponse._(JSObject _) implements JSObject {
  external int get status;
  external JSPromise<JSString> text();
}

SupabaseHttpTransport createPlatformHttpTransport() => _WebHttpTransport();

class _WebHttpTransport implements SupabaseHttpTransport {
  @override
  String? get sameOriginApiBase {
    try {
      final origin = _windowLocation.origin;
      if (origin.isNotEmpty && origin.startsWith('http')) {
        return origin;
      }
    } catch (_) {}
    return null;
  }

  @override
  Map<String, String> readLocalPublicEnv() => const <String, String>{};

  JSObject _newJsObject() => _reflectConstruct(_jsObjectCtor, <JSAny?>[].toJS);

  @override
  Future<SupabaseHttpResponse> send({
    required String method,
    required String url,
    Map<String, String> headers = const <String, String>{},
    String? body,
  }) async {
    try {
      final jsHeaders = _newJsObject();
      headers.forEach((key, value) {
        jsHeaders.setProperty(key.toJS, value.toJS);
      });

      final init = _newJsObject();
      init.setProperty('method'.toJS, method.toUpperCase().toJS);
      init.setProperty('headers'.toJS, jsHeaders);
      if (url.startsWith('/') ||
          (sameOriginApiBase != null && url.startsWith(sameOriginApiBase!))) {
        init.setProperty('credentials'.toJS, 'include'.toJS);
      }
      if (body != null && body.isNotEmpty) {
        init.setProperty('body'.toJS, body.toJS);
      }

      final resp = await _jsFetch(url.toJS, init).toDart;
      final bodyText = (await resp.text().toDart).toDart;
      return SupabaseHttpResponse(statusCode: resp.status, body: bodyText);
    } catch (e) {
      return SupabaseHttpResponse(
        statusCode: 503,
        body: jsonEncode(<String, String>{'error': e.toString()}),
      );
    }
  }
}
