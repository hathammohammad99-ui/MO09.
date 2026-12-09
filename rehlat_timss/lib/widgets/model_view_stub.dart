import 'package:flutter/widgets.dart';

import 'model_catalog.dart';

/// منصة غير مدعومة: لا تظهر المجسمات.
Widget buildPlatformViewer({
  required ModelInfo info,
  required bool showHotspots,
  required bool autoRotate,
  required int? selected,
  required ValueChanged<int>? onPartTap,
}) {
  throw UnsupportedError('عرض المجسمات غير مدعوم على هذه المنصة');
}
