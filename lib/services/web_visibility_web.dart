import 'dart:js_interop';

import 'web_visibility_stub.dart';

export 'web_visibility_stub.dart'
    show PlatformFocusWatcher, VoidFocusLostCallback;

@JS('window')
external _JSWindowTarget get _jsWindow;

@JS('document')
external _JSDocumentTarget get _jsDocument;

extension type _JSWindowTarget._(JSObject _) implements JSObject {
  external void addEventListener(JSString type, JSFunction listener);
  external void removeEventListener(JSString type, JSFunction listener);
}

extension type _JSDocumentTarget._(JSObject _) implements JSObject {
  external bool get hidden;
  external void addEventListener(JSString type, JSFunction listener);
  external void removeEventListener(JSString type, JSFunction listener);
}

PlatformFocusWatcher registerPlatformFocusWatcher(
  VoidFocusLostCallback onFocusLost,
) => _WebFocusWatcher(onFocusLost);

class _WebFocusWatcher implements PlatformFocusWatcher {
  _WebFocusWatcher(this._onFocusLost) {
    _visibilityHandler = ((JSAny? _) {
      try {
        if (_jsDocument.hidden) {
          _onFocusLost();
        }
      } catch (_) {}
    }).toJS;

    _blurHandler = ((JSAny? _) {
      _onFocusLost();
    }).toJS;

    try {
      _jsDocument.addEventListener('visibilitychange'.toJS, _visibilityHandler);
      _jsWindow.addEventListener('blur'.toJS, _blurHandler);
      _jsWindow.addEventListener('pagehide'.toJS, _blurHandler);
    } catch (_) {}
  }

  final VoidFocusLostCallback _onFocusLost;
  late final JSFunction _visibilityHandler;
  late final JSFunction _blurHandler;

  @override
  void dispose() {
    try {
      _jsDocument.removeEventListener(
        'visibilitychange'.toJS,
        _visibilityHandler,
      );
      _jsWindow.removeEventListener('blur'.toJS, _blurHandler);
      _jsWindow.removeEventListener('pagehide'.toJS, _blurHandler);
    } catch (_) {}
  }
}
