import 'dart:js_interop';
import 'dart:js_interop_unsafe';

/// Web: the YouTube player is an <iframe> in the page, and an iframe takes
/// every click over it — even where Flutter draws a widget on top (the back
/// button, tap-to-show). Turning its pointer events off sends those clicks
/// to Flutter instead. Only the player iframe (srcdoc) is touched.
void blockYoutubeIframePointer() {
  const js = '''
(function walk(root){
  root.querySelectorAll('iframe').forEach(function(f){
    if (f.srcdoc) f.style.pointerEvents = 'none';
  });
  root.querySelectorAll('*').forEach(function(e){
    if (e.shadowRoot) walk(e.shadowRoot);
  });
})(document);
''';
  try {
    globalContext.callMethod('eval'.toJS, js.toJS);
  } catch (_) {
    // Best effort.
  }
}
