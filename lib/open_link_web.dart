import 'dart:js_interop';

@JS('window.open')
external JSObject? _open(JSString url, JSString target);

Future<bool> openExternalLink(Uri uri) async {
  final window = _open(uri.toString().toJS, '_blank'.toJS);
  window?.clearOpener();
  return window != null;
}

extension type _BrowserWindow(JSObject _) implements JSObject {
  external set opener(JSObject? value);
}

extension on JSObject {
  void clearOpener() => _BrowserWindow(this).opener = null;
}
