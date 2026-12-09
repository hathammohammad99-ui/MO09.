import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

/// جزء قابل للنقر في مجسم ثلاثي الأبعاد.
class PartInfo {
  const PartInfo({
    required this.n,
    required this.name,
    required this.info,
    required this.pos,
    required this.normal,
  });

  final int n;
  final String name;
  final String info;
  final List<double> pos;
  final List<double> normal;

  factory PartInfo.fromJson(Map<String, dynamic> j) => PartInfo(
        n: j['n'] as int,
        name: j['name'] as String,
        info: j['info'] as String,
        pos: (j['pos'] as List).map((e) => (e as num).toDouble()).toList(),
        normal: (j['normal'] as List).map((e) => (e as num).toDouble()).toList(),
      );
}

/// وصف مجسم: عنوانه وأجزاؤه وزاوية الكاميرا الابتدائية.
class ModelInfo {
  const ModelInfo({
    required this.key,
    required this.title,
    required this.examHotspots,
    required this.parts,
    required this.orbit,
    required this.fov,
  });

  final String key;
  final String title;

  /// "numbers" تعرض أرقام الأجزاء داخل الأسئلة، و"none" لا تعرض شيئا.
  final String examHotspots;
  final List<PartInfo> parts;
  final String orbit;
  final String fov;

  String get assetPath => 'assets/models/$key.glb';

  factory ModelInfo.fromJson(String key, Map<String, dynamic> j) => ModelInfo(
        key: key,
        title: j['title'] as String,
        examHotspots: j['exam_hotspots'] as String,
        parts: (j['parts'] as List)
            .map((e) => PartInfo.fromJson(e as Map<String, dynamic>))
            .toList(),
        orbit: j['orbit'] as String,
        fov: j['fov'] as String,
      );
}

/// يحمل models.json مرة واحدة ويحتفظ به.
class ModelCatalog {
  ModelCatalog._(this._models);

  final Map<String, ModelInfo> _models;
  static Future<ModelCatalog>? _loading;

  static Future<ModelCatalog> load() => _loading ??= _read();

  static Future<ModelCatalog> _read() async {
    final raw = await rootBundle.loadString('assets/models/models.json');
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return ModelCatalog._({
      for (final e in map.entries)
        e.key: ModelInfo.fromJson(e.key, e.value as Map<String, dynamic>),
    });
  }

  ModelInfo? operator [](String key) => _models[key];

  Iterable<ModelInfo> get all => _models.values;

  /// لتفريغ الذاكرة في الاختبارات.
  static void reset() => _loading = null;
}
