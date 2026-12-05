import 'dart:convert';
import 'dart:js_interop';
// ignore: depend_on_referenced_packages
import 'package:web/web.dart' as web;

Future<bool> downloadDietPlanFile({
  required String filename,
  required String htmlContent,
}) async {
  try {
    final bytes = utf8.encode(htmlContent);
    final blob = web.Blob(
      [bytes.toJS].toJS,
      web.BlobPropertyBag(type: 'text/html;charset=utf-8'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.document.createElement('a') as web.HTMLAnchorElement;
    anchor.href = url;
    anchor.download = filename;
    anchor.style.display = 'none';
    web.document.body?.append(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
    return true;
  } catch (_) {
    return false;
  }
}
