import 'diet_plan_download_stub.dart'
    if (dart.library.js_interop) 'diet_plan_download_web.dart' as platform;

/// Triggers a file download in Web browsers; returns `false` on mobile/tests so
/// the caller can display a clean preview/copy dialog instead.
Future<bool> downloadDietPlanDocument({
  required String filename,
  required String htmlContent,
}) {
  return platform.downloadDietPlanFile(
    filename: filename,
    htmlContent: htmlContent,
  );
}
