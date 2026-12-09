import 'package:flutter/material.dart';

import '../core/errors.dart';
import '../core/models.dart';
import '../core/scope.dart';
import '../core/theme.dart';
import 'common.dart';
import 'math_text.dart';

/// بطاقة نتيجة التصحيح المقالي بالذكاء الاصطناعي.
class EssayFeedbackCard extends StatelessWidget {
  const EssayFeedbackCard({super.key, required this.grade});

  final EssayGrade grade;

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) {
    final full = grade.isFull;
    final zero = grade.points == 0;
    final color = full
        ? AppColors.green
        : (zero ? AppColors.red : AppColors.orange);
    return AppCard(
      border: color,
      color: color.withValues(alpha: 0.07),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                full ? Icons.celebration_rounded : Icons.auto_awesome_rounded,
                color: color,
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'علامتك: ${_fmt(grade.points)} من ${_fmt(grade.maxPoints)}',
                  style: tx(21, weight: 800, color: color),
                ),
              ),
              if (grade.xp > 0)
                Pill(
                  '+${grade.xp} نقطة',
                  color: AppColors.yellowDark,
                  icon: Icons.bolt_rounded,
                ),
            ],
          ),
          if (grade.summary.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(grade.summary, style: tx(17)),
          ],
          for (final g in grade.good)
            _Line(
              icon: Icons.check_circle_rounded,
              color: AppColors.green,
              text: g,
            ),
          for (final g in grade.improve)
            _Line(
              icon: Icons.lightbulb_rounded,
              color: AppColors.orange,
              text: g,
            ),
          if (grade.modelAnswer.isNotEmpty) ...[
            const SizedBox(height: 10),
            Material(
              color: Colors.transparent,
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text(
                    'شاهد الإجابة النموذجية',
                    style: tx(17, weight: 800, color: AppColors.primary),
                  ),
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: MathText(grade.modelAnswer, style: tx(17)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: tx(16))),
        ],
      ),
    );
  }
}

/// زر "لماذا أخطأت؟" الذي يستدعي المدرب الذكي ويعرض الشرح.
class CoachSection extends StatefulWidget {
  const CoachSection({super.key, required this.answerId, this.initial});

  final int answerId;
  final CoachNote? initial;

  @override
  State<CoachSection> createState() => _CoachSectionState();
}

class _CoachSectionState extends State<CoachSection> {
  CoachNote? _note;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _note = widget.initial;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final n = await AppScope.read(context).repo.coach(widget.answerId);
      if (mounted) setState(() => _note = n);
    } catch (e) {
      if (mounted) setState(() => _error = arabicError(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = _note;
    if (n == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BigButton(
            label: 'لماذا أخطأت؟',
            icon: Icons.psychology_alt_rounded,
            color: AppColors.primary,
            loading: _loading,
            height: 52,
            onPressed: _load,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: tx(15, color: AppColors.red)),
            ),
        ],
      );
    }
    return AppCard(
      color: const Color(0xFFF1EDFF),
      border: AppColors.primary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.psychology_alt_rounded,
                color: AppColors.primary,
                size: 28,
              ),
              const SizedBox(width: 8),
              Text(
                'مدربك الذكي',
                style: tx(19, weight: 800, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (n.why.isNotEmpty) _CoachLine(title: 'سبب الخطأ', text: n.why),
          if (n.idea.isNotEmpty)
            _CoachLine(title: 'الفكرة الصحيحة', text: n.idea),
          if (n.tip.isNotEmpty) _CoachLine(title: 'نصيحة', text: n.tip),
        ],
      ),
    );
  }
}

class _CoachLine extends StatelessWidget {
  const _CoachLine({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tx(15, weight: 800, color: AppColors.muted)),
          MathText(text, style: tx(17)),
        ],
      ),
    );
  }
}
