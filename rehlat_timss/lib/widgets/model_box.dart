import 'package:flutter/material.dart';

import '../core/theme.dart';
import 'model_catalog.dart';
import 'model_view.dart';

/// إطار المجسم: يحمل الوصف، يعرض مؤشر تحميل، ويضع المجسم داخل بطاقة مدورة.
class ModelBox extends StatelessWidget {
  const ModelBox({
    super.key,
    required this.modelKey,
    this.height = 280,
    this.hotspots = true,
    this.examMode = false,
    this.autoRotate = false,
    this.selected,
    this.onPartTap,
  });

  final String modelKey;
  final double height;
  final bool hotspots;

  /// داخل الامتحان تظهر أرقام الأجزاء فقط إذا كان السؤال يشير إليها.
  final bool examMode;
  final bool autoRotate;
  final int? selected;
  final ValueChanged<int>? onPartTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF16205A), Color(0xFF080C26)],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.teal.withValues(alpha: 0.6), width: 2),
        boxShadow: neonGlow(AppColors.teal, blur: 22, alpha: 0.25),
      ),
      clipBehavior: Clip.antiAlias,
      child: FutureBuilder<ModelCatalog>(
        future: ModelCatalog.load(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text(
                'تعذر تحميل المجسم',
                style: TextStyle(color: AppColors.muted),
              ),
            );
          }
          final info = snap.data?[modelKey];
          if (info == null) {
            return const Center(child: CircularProgressIndicator());
          }
          return Stack(
            children: [
              Positioned.fill(
                child: buildPlatformViewer(
                  info: info,
                  showHotspots:
                      hotspots &&
                      info.parts.isNotEmpty &&
                      (!examMode || info.examHotspots == 'numbers'),
                  autoRotate: autoRotate,
                  selected: selected,
                  onPartTap: onPartTap,
                ),
              ),
              Positioned(
                bottom: 8,
                right: 12,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.ink.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      'اسحب لتدوير المجسم',
                      style: TextStyle(fontSize: 12, color: AppColors.muted),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
