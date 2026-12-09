import 'package:flutter/material.dart';

import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/model_box.dart';
import '../../widgets/model_catalog.dart';

const _labModels = <String, (IconData, Color, String)>{
  'plant_cell': (
    Icons.eco_rounded,
    AppColors.green,
    'تعرف على أجزاء الخلية النباتية',
  ),
  'animal_cell': (
    Icons.bubble_chart_rounded,
    AppColors.pink,
    'تعرف على أجزاء الخلية الحيوانية',
  ),
  'respiratory': (Icons.air_rounded, AppColors.teal, 'رحلة الهواء داخل جسمك'),
  'solar_system': (Icons.wb_sunny_rounded, AppColors.orange, 'الشمس وكواكبها'),
  'volcano': (Icons.landscape_rounded, AppColors.red, 'كيف ينفجر البركان؟'),
  'circuit': (
    Icons.bolt_rounded,
    AppColors.yellowDark,
    'الدارة الكهربائية البسيطة',
  ),
};

/// مختبر العلوم: مجسمات ثلاثية الأبعاد يمكن تدويرها والنقر على أجزائها.
class LabScreen extends StatelessWidget {
  const LabScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('مختبر العلوم')),
      body: PageShell(
        child: FutureBuilder<ModelCatalog>(
          future: ModelCatalog.load(),
          builder: (context, snap) {
            if (snap.hasError)
              return const Center(child: Text('تعذر تحميل المجسمات.'));
            final cat = snap.data;
            if (cat == null) return const LoadingView();
            return ListView(
              children: [
                Text(
                  'اختر مجسما، دوره بإصبعك، واضغط على الأرقام لتعرف كل جزء.',
                  style: tx(16, color: AppColors.muted),
                ),
                const SizedBox(height: 14),
                for (final e in _labModels.entries)
                  if (cat[e.key] != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => LabModelScreen(info: cat[e.key]!),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 62,
                              height: 62,
                              decoration: BoxDecoration(
                                color: e.value.$2.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Icon(
                                e.value.$1,
                                color: e.value.$2,
                                size: 34,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cat[e.key]!.title,
                                    style: tx(20, weight: 800),
                                  ),
                                  Text(
                                    e.value.$3,
                                    style: tx(14, color: AppColors.muted),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_left_rounded,
                              color: AppColors.muted,
                              size: 30,
                            ),
                          ],
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class LabModelScreen extends StatefulWidget {
  const LabModelScreen({super.key, required this.info});

  final ModelInfo info;

  @override
  State<LabModelScreen> createState() => _LabModelScreenState();
}

class _LabModelScreenState extends State<LabModelScreen> {
  int? _selected;

  @override
  void initState() {
    super.initState();
    // تسجيل الزيارة يغذي تحدي المختبر الأسبوعي. فشله لا يمنع التعلم.
    AppScope.read(
      context,
    ).repo.recordLabVisit(widget.info.key).catchError((Object _) {});
  }

  @override
  Widget build(BuildContext context) {
    final info = widget.info;
    PartInfo? part;
    for (final p in info.parts) {
      if (p.n == _selected) part = p;
    }
    return Scaffold(
      appBar: AppBar(title: Text(info.title)),
      body: PageShell(
        child: ListView(
          children: [
            ModelBox(
              modelKey: info.key,
              height: 340,
              selected: _selected,
              onPartTap: (n) => setState(() => _selected = n),
            ),
            const SizedBox(height: 14),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: part == null
                  ? AppCard(
                      key: const ValueKey('none'),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.touch_app_rounded,
                            color: AppColors.primary,
                            size: 30,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'اضغط على رقم فوق المجسم أو على اسم جزء من القائمة.',
                              style: tx(16),
                            ),
                          ),
                        ],
                      ),
                    )
                  : AppCard(
                      key: ValueKey(part.n),
                      border: AppColors.primary,
                      color: AppColors.cardAlt,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: AppColors.primary,
                                child: Text(
                                  '${part.n}',
                                  style: tx(
                                    16,
                                    weight: 800,
                                    color: AppColors.ink,
                                    height: 1.1,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  part.name,
                                  style: tx(21, weight: 800),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(part.info, style: tx(17, height: 1.7)),
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 14),
            Text('الأجزاء', style: tx(20, weight: 800)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in info.parts)
                  ChoiceChip(
                    selected: p.n == _selected,
                    label: Text(
                      '${p.n}. ${p.name}',
                      style: tx(
                        15,
                        weight: 700,
                        color: p.n == _selected ? AppColors.ink : AppColors.text,
                      ),
                    ),
                    selectedColor: AppColors.teal,
                    backgroundColor: AppColors.card,
                    side: const BorderSide(color: AppColors.line),
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _selected = p.n),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
