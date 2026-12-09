import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/math_text.dart';
import '../exam/result_screen.dart' show timeColor;
import 'teacher_home.dart' show accuracyColor;

/// ملف طالب واحد للمعلم: مجالاته ووقته وأخطاؤه المتكررة ومحاولاته.
class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({super.key, required this.student});

  final StudentRow student;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  StudentDetail? _d;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await AppScope.read(
        context,
      ).repo.teacherStudent(widget.student.id);
      if (mounted) setState(() => _d = d);
    } catch (e) {
      if (mounted) setState(() => _error = arabicError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.student;
    final d = _d;
    return Scaffold(
      appBar: AppBar(title: Text(s.fullName)),
      body: PageShell(
        maxWidth: 900,
        child: _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : d == null
            ? const LoadingView()
            : ListView(
                children: [
                  AppCard(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Pill(
                          'الصف ${s.grade == 4 ? 'الرابع' : 'الثامن'}',
                          color: AppColors.primary,
                        ),
                        Pill(
                          s.school,
                          color: AppColors.muted,
                          icon: Icons.school_rounded,
                        ),
                        Pill(
                          'المستوى ${s.level}',
                          color: AppColors.primary,
                          icon: Icons.military_tech_rounded,
                        ),
                        Pill(
                          '${s.xp} خبرة',
                          color: AppColors.yellowDark,
                          icon: Icons.bolt_rounded,
                        ),
                      ],
                    ),
                  ),
                  if (d.repeated.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    for (final r in d.repeated)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: AppCard(
                          color: AppColors.red.withValues(alpha: 0.07),
                          border: AppColors.red,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                color: AppColors.red,
                                size: 30,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'خطأ متكرر في ${r.name}: ${r.wrong} أخطاء من آخر ${r.total} إجابة، والدقة ${r.accuracy}%.',
                                  style: tx(16, weight: 600),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: 16),
                  Text('المجالات والوقت', style: tx(21, weight: 800)),
                  const SizedBox(height: 8),
                  if (d.domains.where((x) => x.answered > 0).isEmpty)
                    Text(
                      'لا إجابات بعد.',
                      style: tx(16, color: AppColors.muted),
                    ),
                  for (final x in d.domains.where((x) => x.answered > 0))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    x.name,
                                    style: tx(17, weight: 800),
                                  ),
                                ),
                                Text(
                                  '${x.accuracy ?? 0}%',
                                  style: tx(
                                    17,
                                    weight: 800,
                                    color: accuracyColor(x.accuracy),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            BarMeter(
                              value: (x.accuracy ?? 0) / 100,
                              color: accuracyColor(x.accuracy),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Container(
                                  width: 14,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    color: timeColor(x.avgTimeMs),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'متوسط الوقت ${formatDuration(x.avgTimeMs)} · ${x.answered} إجابة',
                                  style: tx(13, color: AppColors.muted),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text('آخر المحاولات', style: tx(21, weight: 800)),
                  const SizedBox(height: 8),
                  if (d.attempts.isEmpty)
                    Text(
                      'لا محاولات بعد.',
                      style: tx(16, color: AppColors.muted),
                    ),
                  for (final a in d.attempts)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                subjectNames[a.subject] ?? a.subject,
                                style: tx(17, weight: 700),
                              ),
                            ),
                            if (a.finishedAt != null)
                              Text(
                                formatDate(a.finishedAt!),
                                style: tx(14, color: AppColors.muted),
                              ),
                            const SizedBox(width: 10),
                            if (a.subject == 'game')
                              Pill(
                                a.won == true ? 'هرب' : 'لم يهرب',
                                color: a.won == true
                                    ? AppColors.green
                                    : AppColors.red,
                              )
                            else if (a.percent != null)
                              Pill(
                                '${a.percent!.round()}%',
                                color: accuracyColor(a.percent!.round()),
                              ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  Text('أخطاؤه الأخيرة', style: tx(21, weight: 800)),
                  const SizedBox(height: 8),
                  if (d.mistakes.isEmpty)
                    Text(
                      'لا أخطاء مسجلة.',
                      style: tx(16, color: AppColors.muted),
                    ),
                  for (final m in d.mistakes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: AppCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    m.domainName,
                                    style: tx(
                                      14,
                                      weight: 700,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                                if (m.corrected)
                                  const Pill(
                                    'صححه',
                                    color: AppColors.green,
                                    icon: Icons.check_rounded,
                                  ),
                              ],
                            ),
                            MathText(
                              m.prompt,
                              style: tx(16, weight: 600, height: 1.6),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'إجابته: ${m.given}',
                              style: tx(14, weight: 700, color: AppColors.red),
                            ),
                            Text(
                              'الصحيح: ${m.correct}',
                              style: tx(
                                14,
                                weight: 700,
                                color: AppColors.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}
