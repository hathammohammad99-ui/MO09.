import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/math_text.dart';
import '../exam/result_screen.dart' show timeColor;
import 'student_detail_screen.dart';

Color accuracyColor(int? a) => a == null
    ? AppColors.muted
    : (a >= 75
          ? AppColors.green
          : (a >= 50 ? AppColors.orange : AppColors.red));

/// لوحة المعلم: الطلاب ومستوياتهم، الأخطاء الشائعة، وأضعف المجالات.
class TeacherHome extends StatefulWidget {
  const TeacherHome({super.key});

  @override
  State<TeacherHome> createState() => _TeacherHomeState();
}

class _TeacherHomeState extends State<TeacherHome> {
  TeacherOverview? _data;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final d = await AppScope.read(context).repo.teacherOverview();
      if (mounted) setState(() => _data = d);
    } catch (e) {
      if (mounted) setState(() => _error = arabicError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final data = _data;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'لوحة المعلم${app.teacherName == null ? '' : ' · ${app.teacherName}'}',
          ),
          actions: [
            IconButton(
              tooltip: 'تحديث',
              onPressed: _load,
              icon: const Icon(Icons.refresh_rounded),
            ),
            IconButton(
              tooltip: 'تسجيل الخروج',
              icon: const Icon(Icons.logout_rounded),
              onPressed: () async {
                if (await confirmDialog(
                  context,
                  title: 'تسجيل الخروج',
                  body: 'هل تريد الخروج؟',
                  yes: 'خروج',
                  no: 'بقاء',
                )) {
                  await app.signOut();
                }
              },
            ),
          ],
          bottom: TabBar(
            labelStyle: tx(16, weight: 800),
            unselectedLabelStyle: tx(16, weight: 600),
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.muted,
            tabs: const [
              Tab(text: 'الطلاب'),
              Tab(text: 'الأخطاء الشائعة'),
              Tab(text: 'المجالات'),
            ],
          ),
        ),
        body: PageShell(
          maxWidth: 980,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: _error != null
              ? ErrorView(message: _error!, onRetry: _load)
              : data == null
              ? const LoadingView()
              : TabBarView(
                  children: [
                    _StudentsTab(data: data),
                    _CommonTab(items: data.common),
                    _DomainsTab(items: data.domains),
                  ],
                ),
        ),
      ),
    );
  }
}

class _StudentsTab extends StatefulWidget {
  const _StudentsTab({required this.data});

  final TeacherOverview data;

  @override
  State<_StudentsTab> createState() => _StudentsTabState();
}

class _StudentsTabState extends State<_StudentsTab> {
  int? _grade;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final all = widget.data.students;
    final list = all
        .where(
          (s) =>
              (_grade == null || s.grade == _grade) &&
              (_query.isEmpty ||
                  s.fullName.contains(_query) ||
                  s.school.contains(_query)),
        )
        .toList();
    final flagged = all.where((s) => s.repeated.isNotEmpty).length;
    return ListView(
      children: [
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _Summary(
                label: 'عدد الطلاب',
                value: '${all.length}',
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Summary(
                label: 'لديهم خطأ متكرر',
                value: '$flagged',
                color: AppColors.red,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(
            hintText: 'ابحث باسم الطالب أو المدرسة',
            prefixIcon: Icon(Icons.search_rounded),
          ),
          onChanged: (v) => setState(() => _query = v.trim()),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            for (final g in <int?>[null, 4, 8])
              ChoiceChip(
                label: Text(
                  g == null
                      ? 'كل الصفوف'
                      : 'الصف ${g == 4 ? 'الرابع' : 'الثامن'}',
                  style: tx(
                    15,
                    weight: 700,
                    color: _grade == g ? AppColors.ink : AppColors.text,
                  ),
                ),
                selected: _grade == g,
                selectedColor: AppColors.teal,
                backgroundColor: AppColors.card,
                showCheckmark: false,
                onSelected: (_) => setState(() => _grade = g),
              ),
          ],
        ),
        const SizedBox(height: 12),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(30),
            child: Text(
              all.isEmpty ? 'لم يسجل أي طالب بعد.' : 'لا نتائج مطابقة.',
              style: tx(17, color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
          ),
        for (final s in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => StudentDetailScreen(student: s),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.15,
                        ),
                        child: Text(
                          '${s.level}',
                          style: tx(
                            17,
                            weight: 800,
                            color: AppColors.primary,
                            height: 1.1,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.fullName, style: tx(18, weight: 800)),
                            Text(
                              '${s.school} · الصف ${s.grade == 4 ? 'الرابع' : 'الثامن'}',
                              style: tx(14, color: AppColors.muted),
                            ),
                          ],
                        ),
                      ),
                      if (s.avgPercent != null)
                        Pill(
                          '${s.avgPercent}%',
                          color: accuracyColor(s.avgPercent),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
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
                      Pill(
                        '${s.examsDone} امتحانات',
                        color: AppColors.teal,
                        icon: Icons.fact_check_rounded,
                      ),
                      if (s.weakest != null)
                        Pill(
                          'الأضعف: ${s.weakest!.name} ${s.weakest!.accuracy}%',
                          color: AppColors.orange,
                          icon: Icons.trending_down_rounded,
                        ),
                      for (final r in s.repeated)
                        Pill(
                          'خطأ متكرر: ${r.name}',
                          color: AppColors.red,
                          icon: Icons.warning_amber_rounded,
                        ),
                    ],
                  ),
                  if (s.lastActive != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'آخر نشاط: ${formatDate(s.lastActive!)}',
                      style: tx(13, color: AppColors.muted),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Text(value, style: tx(30, weight: 800, color: color, height: 1.2)),
          Text(label, style: tx(14, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _CommonTab extends StatelessWidget {
  const _CommonTab({required this.items});

  final List<CommonMistake> items;

  @override
  Widget build(BuildContext context) {
    final shown = items.where((m) => m.wrong > 0).toList();
    if (shown.isEmpty) {
      return Center(
        child: Text(
          'لا توجد أخطاء مسجلة بعد.',
          style: tx(17, color: AppColors.muted),
        ),
      );
    }
    return ListView(
      children: [
        const SizedBox(height: 8),
        Text(
          'الأسئلة الأكثر خطأ بين الطلاب، مرتبة من الأعلى.',
          style: tx(15, color: AppColors.muted),
        ),
        const SizedBox(height: 10),
        for (final m in shown)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Pill(
                        'الصف ${m.grade == 4 ? 'الرابع' : 'الثامن'}',
                        color: AppColors.primary,
                      ),
                      Pill(
                        m.domainName,
                        color: m.subject == 'math'
                            ? AppColors.teal
                            : AppColors.pink,
                      ),
                      Pill(
                        'أخطأ ${m.wrong} من ${m.total}',
                        color: AppColors.red,
                        icon: Icons.close_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  MathText(m.prompt, style: tx(16, weight: 600, height: 1.6)),
                  const SizedBox(height: 6),
                  Text(
                    'الصحيح: ${m.correctText}',
                    style: tx(14, weight: 700, color: AppColors.green),
                  ),
                  if (m.topWrong != null)
                    Text(
                      'أكثر إجابة خاطئة: ${m.topWrong}',
                      style: tx(14, weight: 700, color: AppColors.red),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DomainsTab extends StatelessWidget {
  const _DomainsTab({required this.items});

  final List<({int grade, DomainStat stat})> items;

  @override
  Widget build(BuildContext context) {
    final answered = items
        .where((e) => e.stat.answered > 0 && e.stat.accuracy != null)
        .toList();
    if (answered.isEmpty) {
      return Center(
        child: Text(
          'لا توجد إجابات كافية بعد.',
          style: tx(17, color: AppColors.muted),
        ),
      );
    }
    answered.sort((a, b) => a.stat.accuracy!.compareTo(b.stat.accuracy!));
    final weakest = answered.first;
    return ListView(
      children: [
        const SizedBox(height: 8),
        AppCard(
          color: AppColors.red.withValues(alpha: 0.07),
          border: AppColors.red,
          child: Row(
            children: [
              const Icon(Icons.flag_rounded, color: AppColors.red, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'أضعف مجال عند كل الطلاب: ${weakest.stat.name} (الصف ${weakest.grade == 4 ? 'الرابع' : 'الثامن'}) بدقة ${weakest.stat.accuracy}%',
                  style: tx(17, weight: 700),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final e in answered)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: AppCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${e.stat.name} · الصف ${e.grade == 4 ? 'الرابع' : 'الثامن'}',
                          style: tx(17, weight: 800),
                        ),
                      ),
                      Text(
                        '${e.stat.accuracy}%',
                        style: tx(
                          18,
                          weight: 800,
                          color: accuracyColor(e.stat.accuracy),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  BarMeter(
                    value: e.stat.accuracy! / 100,
                    color: accuracyColor(e.stat.accuracy),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: timeColor(e.stat.avgTimeMs),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'متوسط الوقت ${formatDuration(e.stat.avgTimeMs)} · ${e.stat.answered} إجابة',
                        style: tx(14, color: AppColors.muted),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
