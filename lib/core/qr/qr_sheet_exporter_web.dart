import 'dart:async';
import 'dart:js_interop';

Future<void> downloadHtmlSheet({
  required String filename,
  required String htmlContent,
}) async {
  final blob = _JsBlob(
    <JSString>[htmlContent.toJS].toJS,
    _JsBlobOptions(type: 'text/html;charset=utf-8'),
  );
  final url = _JsUrl.createObjectURL(blob);
  final anchor = _document.createElement('a');
  anchor.href = url;
  anchor.download = filename;
  anchor.style.display = 'none';

  final body = _document.body;
  body?.appendChild(anchor);
  anchor.click();
  body?.removeChild(anchor);
  _JsUrl.revokeObjectURL(url);
}

Future<void> printHtmlSheet({
  required String htmlContent,
}) async {
  final popup = _window.open('', '_blank');
  if (popup != null) {
    final doc = popup.document;
    doc.open();
    doc.write(htmlContent);
    doc.close();
    popup.focus();
    popup.print();
    return;
  }

  final body = _document.body;
  if (body == null) {
    throw StateError('Unable to open print window or access document body.');
  }

  final iframe = _document.createElement('iframe');
  iframe.style.position = 'fixed';
  iframe.style.width = '0';
  iframe.style.height = '0';
  iframe.style.border = '0';

  final completer = Completer<void>();
  late final JSFunction onLoad;
  onLoad = ((JSAny? _) {
    try {
      final frameWindow = iframe.contentWindow;
      if (frameWindow == null) {
        if (!completer.isCompleted) {
          completer.completeError(
            StateError(
              'Print popup was blocked and iframe fallback is unavailable.',
            ),
          );
        }
        return;
      }
      frameWindow.focus();
      frameWindow.print();
      if (!completer.isCompleted) {
        completer.complete();
      }
    } finally {
      Future<void>.delayed(const Duration(seconds: 2), () {
        try {
          body.removeChild(iframe);
        } catch (_) {}
      });
    }
  }).toJS;

  iframe.addEventListener('load', onLoad);
  iframe.srcdoc = htmlContent;
  body.appendChild(iframe);

  await completer.future.timeout(
    const Duration(seconds: 5),
    onTimeout: () {
      try {
        body.removeChild(iframe);
      } catch (_) {}
      throw StateError(
        'Print popup was blocked and iframe fallback timed out.',
      );
    },
  );
}

@JS('document')
external _JsDocument get _document;

@JS('window')
external _JsWindow get _window;

@JS('Blob')
extension type _JsBlob._(JSObject _) implements JSObject {
  external factory _JsBlob(JSArray<JSString> parts, _JsBlobOptions options);
}

@JS()
@anonymous
extension type _JsBlobOptions._(JSObject _) implements JSObject {
  external factory _JsBlobOptions({String type});
}

@JS('URL')
extension type _JsUrl._(JSObject _) implements JSObject {
  external static String createObjectURL(_JsBlob blob);
  external static void revokeObjectURL(String url);
}

extension type _JsWindow._(JSObject _) implements JSObject {
  external _JsWindow? open(String url, String target);
  external _JsDocument get document;
  external void focus();
  external void print();
}

extension type _JsDocument._(JSObject _) implements JSObject {
  external _JsElement? get body;
  external _JsElement createElement(String tagName);
  external void open();
  external void write(String html);
  external void close();
}

extension type _JsElement._(JSObject _) implements JSObject {
  external set href(String value);
  external set download(String value);
  external set srcdoc(String value);
  external _JsStyle get style;
  external _JsWindow? get contentWindow;
  external void appendChild(_JsElement child);
  external void removeChild(_JsElement child);
  external void click();
  external void addEventListener(String type, JSFunction listener);
}

extension type _JsStyle._(JSObject _) implements JSObject {
  external set display(String value);
  external set position(String value);
  external set width(String value);
  external set height(String value);
  external set border(String value);
}
