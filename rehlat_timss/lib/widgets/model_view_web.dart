import 'dart:js_interop';
import 'dart:ui_web' as ui_web;

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import 'model_catalog.dart';
import 'model_html.dart';

/// عارض المجسمات للويب: iframe يشغل model-viewer المرفق مع التطبيق.
Widget buildPlatformViewer({
  required ModelInfo info,
  required bool showHotspots,
  required bool autoRotate,
  required int? selected,
  required ValueChanged<int>? onPartTap,
}) {
  return _WebViewer(
    info: info,
    showHotspots: showHotspots,
    autoRotate: autoRotate,
    selected: selected,
    onPartTap: onPartTap,
  );
}

int _counter = 0;

class _WebViewer extends StatefulWidget {
  const _WebViewer({
    required this.info,
    required this.showHotspots,
    required this.autoRotate,
    required this.selected,
    required this.onPartTap,
  });

  final ModelInfo info;
  final bool showHotspots;
  final bool autoRotate;
  final int? selected;
  final ValueChanged<int>? onPartTap;

  @override
  State<_WebViewer> createState() => _WebViewerState();
}

class _WebViewerState extends State<_WebViewer> {
  late final String _viewType = 'rehlat-model-${_counter++}';
  web.HTMLIFrameElement? _frame;
  JSFunction? _listener;

  @override
  void initState() {
    super.initState();
    final base = Uri.base;
    final prefix = base.resolve('assets/').toString();
    final html = modelPageHtml(
      info: widget.info,
      modelUrl: '${prefix}assets/models/${widget.info.key}.glb',
      scriptUrl:
          '${prefix}packages/model_viewer_plus/assets/model-viewer.min.js',
      showHotspots: widget.showHotspots,
      autoRotate: widget.autoRotate,
      background: 'transparent',
    );
    ui_web.platformViewRegistry.registerViewFactory(_viewType, (int id) {
      final f = web.HTMLIFrameElement()
        ..srcdoc = html.toJS
        ..style.border = 'none'
        ..style.width = '100%'
        ..style.height = '100%'
        ..allow = 'fullscreen';
      _frame = f;
      return f;
    });
    _listener = ((web.MessageEvent e) {
      if (e.source != _frame?.contentWindow) return;
      final d = e.data;
      if (d.isA<JSString>()) {
        final s = (d as JSString).toDart;
        if (s.startsWith('part:')) {
          final n = int.tryParse(s.substring(5));
          if (n != null) widget.onPartTap?.call(n);
        }
      }
    }).toJS;
    web.window.addEventListener('message', _listener);
  }

  @override
  void didUpdateWidget(covariant _WebViewer old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected && widget.selected != null) {
      _frame?.contentWindow?.postMessage(
        'select:${widget.selected}'.toJS,
        '*'.toJS,
      );
    }
  }

  @override
  void dispose() {
    if (_listener != null) web.window.removeEventListener('message', _listener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => HtmlElementView(viewType: _viewType);
}
