import 'dart:convert';

import 'model_catalog.dart';

/// يبني HTML أزرار الأجزاء (hotspots) داخل عنصر model-viewer.
String hotspotsHtml(ModelInfo info) {
  final b = StringBuffer();
  for (final p in info.parts) {
    final pos = p.pos.join(' ');
    final nrm = p.normal.join(' ');
    b.writeln(
      '<button class="hs" slot="hotspot-${p.n}" data-position="$pos" '
      'data-normal="$nrm" data-visibility-attribute="visible" '
      'data-part="${p.n}" aria-label="${const HtmlEscape().convert(p.name)}">${p.n}</button>',
    );
  }
  return b.toString();
}

const String hotspotCss = '''
.hs{width:30px;height:30px;border-radius:50%;border:3px solid #00E5FF;background:#050816;color:#00E5FF;
font:700 15px Cairo,Arial,sans-serif;display:flex;align-items:center;justify-content:center;
box-shadow:0 0 12px rgba(0,229,255,.7);cursor:pointer;padding:0;transition:transform .15s,background .15s;}
.hs:hover{transform:scale(1.15);}
.hs.sel{background:#00E5FF;color:#050816;transform:scale(1.3);box-shadow:0 0 18px rgba(0,229,255,.95);}
.hs[data-visible]{opacity:1;}
''';

/// سكربت النقر: يرسل رقم الجزء إلى فلاتر، ويستقبل أمر تحديد جزء.
/// القناة PartTap في الجوال، ورسائل postMessage في الويب.
const String hotspotJs = '''
(function(){
  function send(n){
    if (window.PartTap) { window.PartTap.postMessage(String(n)); }
    else if (window.parent && window.parent !== window) { window.parent.postMessage('part:' + n, '*'); }
  }
  function select(n){
    document.querySelectorAll('.hs').forEach(function(h){
      h.classList.toggle('sel', h.getAttribute('data-part') === String(n));
    });
  }
  document.querySelectorAll('.hs').forEach(function(h){
    h.addEventListener('click', function(){ var n = h.getAttribute('data-part'); select(n); send(n); });
  });
  window.addEventListener('message', function(e){
    if (typeof e.data === 'string' && e.data.indexOf('select:') === 0) { select(e.data.substring(7)); }
  });
  window.__selectPart = select;
})();
''';

/// صفحة HTML كاملة لعرض مجسم داخل iframe (نسخة الويب).
String modelPageHtml({
  required ModelInfo info,
  required String modelUrl,
  required String scriptUrl,
  required bool showHotspots,
  required bool autoRotate,
  required String background,
}) {
  final inner = showHotspots ? hotspotsHtml(info) : '';
  return '''<!doctype html>
<html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<style>html,body{margin:0;height:100%;background:$background;overflow:hidden}
model-viewer{width:100%;height:100%;background:$background;--poster-color:transparent}
$hotspotCss</style>
<script type="module" src="$scriptUrl"></script></head>
<body>
<model-viewer id="mv" src="$modelUrl" alt="${const HtmlEscape().convert(info.title)}" camera-controls
 touch-action="pan-y" camera-orbit="${info.orbit}" field-of-view="${info.fov}"
 min-hotspot-opacity="0.35" shadow-intensity="0.7" exposure="1.05" interaction-prompt="none"
 ${autoRotate ? 'auto-rotate' : ''}>
$inner
</model-viewer>
<script>$hotspotJs</script>
</body></html>''';
}
