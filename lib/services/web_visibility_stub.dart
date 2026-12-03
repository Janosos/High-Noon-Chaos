typedef VoidFocusLostCallback = void Function();

abstract class PlatformFocusWatcher {
  void dispose();
}

PlatformFocusWatcher registerPlatformFocusWatcher(
  VoidFocusLostCallback onFocusLost,
) => _NoopFocusWatcher();

class _NoopFocusWatcher implements PlatformFocusWatcher {
  @override
  void dispose() {}
}
