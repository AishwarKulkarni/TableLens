import 'dart:js_interop';
import 'package:web/web.dart' as web;

void triggerBrowserDownload({
  required List<int> bytes,
  required String filename,
  required String mimeType,
}) {
  final jsBytes = bytes.map((b) => b.toJS).toList().toJS;
  final blob = web.Blob([jsBytes].toJS, web.BlobPropertyBag(type: mimeType));
  final url = web.URL.createObjectURL(blob);
  final anchor = web.HTMLAnchorElement()
    ..href = url
    ..target = '_blank'
    ..download = filename;
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}
