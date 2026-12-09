import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/mascot.dart';
import '../../widgets/math_text.dart';

/// لون خلية الخريطة الزمنية: أخضر سريع، أصفر عادي، برتقالي بطيء، أحمر بطيء جدا، رمادي بلا إجابة.
Color timeColor(int ms, {bool answered = true}) {
  if (!answered) return AppColors.line;
  final s = ms / 1000;
  if (s < 20) return AppColors.green;
  if (s < 45) return AppColors.yellow;
  if (s < 90) return AppColors.orange;
  return AppColors.red;
}

/// شاشة النتيجة بعد الامتحان: العلامة والنجوم والخبرة والخريطة الزمنية وتفاصيل كل سؤال.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.summary});

  final AttemptSummary summary;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late AttemptSummary _s = widget.summary;
  bool _regrading = false;

  bool get _isGame => _s.subject == 'game';
  List<ResultItem> get _pending =>
      _s.items.where((i) => i.pendingEssay).toList();

  Future<void> _regrade() async {
    setState(() => _regrading = true);
    final app = AppScope.read(context);
    var failed = false;
    for (final item in _pending) {
      try {
        await app.repo.gradeEssay(item.answerId!);
      } catch (e) {
        failed = true;
        if (mounted) showMessage(context, arabicError(e), error: true);
        break;
      }
    }
    try {
      final fresh = await app.repo.attemptSummary(_s.attemptId);
      if (mounted) setState(() => _s = fresh);
      await app.reloadQuietly();
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    }
    if (mounted) {
      setState(() => _regrading = false);
      if (!failed) showMessage(context, 'تم تصحيح الأسئلة المقالية.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final pct = s.percent;
    final won = s.won ?? false;
    final mood = _isGame
        ? (won ? MascotMood.cheer : MascotMood.sad)
        : (pct >= 60
              ? MascotMood.cheer
              : (pct >= 30 ? MascotMood.happy : MascotMood.sad));
    final title = _isGame
        ? (won ? 'نجحت في الهروب من الكوكب!' : 'لم تنجح هذه المرة')
        : (pct >= 85
              ? 'ممتاز! أداء رائع'
              : pct >= 60
              ? 'أحسنت! أداء جيد'
              : pct >= 30
              ? 'بداية جيدة، كمل وستتحسن'
              : 'لا بأس، راجع أخطاءك وحاول مجددا');
    final scoreText = '${_fmt(s.score)} من ${_fmt(s.maxScore)}';
    return Scaffold(
      body: PageShell(
        child: ListView(
          children: [
            const SizedBox(height: 8),
            Center(child: Mascot(size: 110, mood: mood)),
            const SizedBox(height: 6),
            Text(
              title,
              style: tx(26, weight: 800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subjectNames[s.subject] ?? '',
              style: tx(16, color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            if (!_isGame) Center(child: StarRating(percent: pct)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: _Stat(
                    label: 'العلامة',
                    value: scoreText,
                    icon: Icons.fact_check_rounded,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    label: 'الخبرة المكتسبة',
                    value: '+${s.xpEarned}',
                    icon: Icons.bolt_rounded,
                    color: AppColors.yellowDark,
                  ),
                ),
              ],
            ),
            if (s.bonusXp > 0) ...[
              const SizedBox(height: 8),
              Text(
                'منها ${s.bonusXp} مكافأة إنهاء ${_isGame ? 'اللعبة' : 'الامتحان'}.',
                style: tx(14, color: AppColors.muted),
                textAlign: TextAlign.center,
              ),
            ],
            if (_pending.isNotEmpty) ...[
              const SizedBox(height: 14),
              AppCard(
                border: AppColors.orange,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${_pending.length} سؤال مقالي لم يصحح بعد، وعلامته غير محسوبة في النتيجة.',
                      style: tx(16),
                    ),
                    const SizedBox(height: 10),
                    BigButton(
                      label: 'صحح الآن',
                      icon: Icons.auto_fix_high_rounded,
                      color: AppColors.orange,
                      darkColor: const Color(0xFFCC6A1F),
                      height: 50,
                      loading: _regrading,
                      onPressed: _regrade,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 22),
            Text('خريطة الوقت', style: tx(22, weight: 800)),
            const SizedBox(height: 4),
            Text(
              'كل مربع سؤال. اللون يبين كم أخذ منك من وقت.',
              style: tx(14, color: AppColors.muted),
            ),
            const SizedBox(height: 10),
            _TimeHeatmap(items: s.items),
            const SizedBox(height: 22),
            Text('تفاصيل الأسئلة', style: tx(22, weight: 800)),
            const SizedBox(height: 10),
            for (final i in s.items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ItemRow(item: i),
              ),
            const SizedBox(height: 14),
            BigButton(
              label: 'العودة للرئيسية',
              icon: Icons.home_rounded,
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
      ),
    );
  }
}

String _fmt(double v) =>
    v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(height: 4),
          Text(value, style: tx(24, weight: 800)),
          Text(label, style: tx(14, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _TimeHeatmap extends StatelessWidget {
  const _TimeHeatmap({required this.items});

  final List<ResultItem> items;

  @override
  Widget build(BuildContext context) {
    final answered = items.where((i) => i.answered).toList();
    ResultItem? slowest;
    for (final i in answered) {
      if (slowest == null || i.timeMs > slowest.timeMs) slowest = i;
    }
    final avg = answered.isEmpty
        ? 0
        : answered.fold<int>(0, (a, b) => a + b.timeMs) ~/ answered.length;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final i in items)
                Tooltip(
                  message: i.answered
                      ? 'سؤال ${i.order}: ${formatDuration(i.timeMs)}'
                      : 'سؤال ${i.order}: بلا إجابة',
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: timeColor(i.timeMs, answered: i.answered),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${i.order}',
                          style: tx(
                            17,
                            weight: 800,
                            color: i.answered ? AppColors.ink : AppColors.muted,
                            height: 1.1,
                          ),
                        ),
                        if (i.answered)
                          Text(
                            formatDuration(i.timeMs),
                            style: tx(
                              10,
                              weight: 600,
                              color: AppColors.ink,
                              height: 1.1,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          const Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _Legend(color: AppColors.green, text: 'أقل من 20 ث'),
              _Legend(color: AppColors.yellow, text: '20 إلى 45 ث'),
              _Legend(color: AppColors.orange, text: '45 إلى 90 ث'),
              _Legend(color: AppColors.red, text: 'أكثر من 90 ث'),
            ],
          ),
          if (slowest != null) ...[
            const SizedBox(height: 12),
            Text(
              'معدل وقتك ${formatDuration(avg)} للسؤال. أبطأ سؤال كان رقم ${slowest.order} (${slowest.domainName}) بمدة ${formatDuration(slowest.timeMs)}.',
              style: tx(15),
            ),
          ],
        ],
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 6),
        Text(text, style: tx(13, color: AppColors.muted)),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final ResultItem item;

  @override
  Widget build(BuildContext context) {
    final i = item;
    late final Color color;
    late final IconData icon;
    late final String status;
    if (!i.answered) {
      color = AppColors.muted;
      icon = Icons.remove_circle_outline_rounded;
      status = 'بلا إجابة';
    } else if (i.type == 'essay' && i.points == null) {
      color = AppColors.orange;
      icon = Icons.hourglass_top_rounded;
      status = 'بانتظار التصحيح';
    } else if (i.type == 'essay') {
      final full = i.points! >= i.maxPoints;
      color = full
          ? AppColors.green
          : (i.points! > 0 ? AppColors.orange : AppColors.red);
      icon = full ? Icons.check_circle_rounded : Icons.timelapse_rounded;
      status = '${_fmt(i.points!)} من ${_fmt(i.maxPoints)}';
    } else if (i.isCorrect ?? false) {
      color = AppColors.green;
      icon = Icons.check_circle_rounded;
      status = 'صحيحة';
    } else {
      color = AppColors.red;
      icon = Icons.cancel_rounded;
      status = 'خاطئة';
    }
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'سؤال ${i.order} · ${i.domainName}',
                  style: tx(14, weight: 700, color: AppColors.muted),
                ),
                const SizedBox(height: 2),
                MathText(i.prompt, style: tx(16, height: 1.6)),
                const SizedBox(height: 4),
                Text(
                  '$status${i.answered ? ' · ${formatDuration(i.timeMs)}' : ''}',
                  style: tx(14, weight: 700, color: color),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
