import 'dart:js_interop';

@JS('document.querySelector')
external JSObject? _query(String selector);

extension type _Meta(JSObject _) implements JSObject {
  external void setAttribute(String name, String value);
}

// Web only: a courier app is not a page to pinch-zoom. A zoomed canvas does not reflow, so it looks broken.
void lockViewport() {
  final m = _query('meta[name=viewport]');
  if (m == null) return;
  _Meta(m).setAttribute('content', 'width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no');
}
