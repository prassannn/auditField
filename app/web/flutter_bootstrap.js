{{flutter_js}}
{{flutter_build_config}}

// Start the app WITHOUT Flutter's (deprecated) service worker: FieldAudit
// registers its own offline worker (sw.js) from index.html.
_flutter.loader.load();
