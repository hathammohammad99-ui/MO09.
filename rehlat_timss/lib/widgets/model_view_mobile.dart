import 'package:flutter/widgets.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewController;

import 'model_catalog.dart';
import 'model_html.dart';

/// عارض المجسمات لأندرويد وآيفون (WebView محلي يشغل model-viewer بدون إنترنت).
Widget buildPlatformViewer({
  required ModelInfo info,
  required bool showHotspots,
  required bool autoRotate,
  required int? selected,
  required ValueChanged<int>? onPartTap,
}) {
  return _MobileViewer(
    info: info,
    showHotspots: showHotspots,
    autoRotate: autoRotate,
    selected: selected,
    onPartTap: onPartTap,
  );
}

class _MobileViewer extends StatefulWidget {
  const _MobileViewer({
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
  State<_MobileViewer> createState() => _MobileViewerState();
}

class _MobileViewerState extends State<_MobileViewer> {
  WebViewController? _controller;

  @override
  void didUpdateWidget(covariant _MobileViewer old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected && widget.selected != null) {
      _controller?.runJavaScript(
        'window.__selectPart && window.__selectPart(${widget.selected});',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModelViewer(
      key: ValueKey(
        '${widget.info.key}-${widget.showHotspots}-${widget.autoRotate}',
      ),
      src: widget.info.assetPath,
      alt: widget.info.title,
      ar: false,
      autoRotate: widget.autoRotate,
      cameraControls: true,
      disableZoom: false,
      interactionPrompt: InteractionPrompt.none,
      cameraOrbit: widget.info.orbit,
      fieldOfView: widget.info.fov,
      minHotspotOpacity: 0.35,
      shadowIntensity: 0.7,
      exposure: 1.05,
      backgroundColor: const Color(0x00000000),
      innerModelViewerHtml: widget.showHotspots
          ? hotspotsHtml(widget.info)
          : null,
      relatedCss: hotspotCss,
      relatedJs: widget.showHotspots ? hotspotJs : null,
      javascriptChannels: {
        JavascriptChannel(
          'PartTap',
          onMessageReceived: (m) {
            final n = int.tryParse(m.message);
            if (n != null) widget.onPartTap?.call(n);
          },
        ),
      },
      onWebViewCreated: (c) => _controller = c,
    );
  }
}
