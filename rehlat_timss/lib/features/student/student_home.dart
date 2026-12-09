import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/mascot.dart';
import '../challenges/challenges_screen.dart';
import '../exam/exam_screen.dart';
import '../game/game_screen.dart';
import '../lab/lab_screen.dart';
import '../mistakes/mistakes_screen.dart';

/// يبدأ امتحانا جديدا ويفتح شاشته.
Future<void> launchExam(BuildContext context, String subject) async {
  final app = AppScope.read(context);
  final nav = Navigator.of(context);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  try {
    final session = await app.repo.startExam(subject);
    nav.pop();
    if (subject == 'game') {
      await nav.push(
        MaterialPageRoute<void>(builder: (_) => GameScreen(session: session)),
      );
    } else {
      await nav.push(
        MaterialPageRoute<void>(builder: (_) => ExamScreen(session: session)),
      );
    }
    await app.reloadQuietly();
  } catch (e) {
    nav.pop();
    if (context.mounted) showMessage(context, arabicError(e), error: true);
  }
}

class StudentHome extends StatefulWidget {
  const StudentHome({super.key});

  @override
  State<StudentHome> createState() => _StudentHomeState();
}

class _StudentHomeState extends State<StudentHome> {
  Future<void> _refresh() async {
    try {
      await AppScope.read(context).loadDashboard();
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    }
  }

  Future<void> _go(Widget screen) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    if (mounted) await AppScope.read(context).reloadQuietly();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final d = app.dashboard;
    if (d == null) return const Scaffold(body: LoadingView());
    final low = xpForLevel(d.level);
    final high = xpForLevel(d.level + 1);
    return Scaffold(
      body: PageShell(
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              _Header(
                d: d,
                onLogout: () async {
                  if (await confirmDialog(
                    context,
                    title: 'تسجيل الخروج',
                    body: 'هل تريد الخروج من حسابك؟',
                    yes: 'خروج',
                    no: 'بقاء',
                  )) {
                    await app.signOut();
                  }
                },
              ),
              const SizedBox(height: 14),
              _LevelCard(
                level: d.level,
                xp: d.xp,
                progress: (d.xp - low) / (high - low),
                toNext: high - d.xp,
              ),
              const SizedBox(height: 18),
              BigButton(
                label: 'ابدأ امتحان تيمز (10 أسئلة)',
                icon: Icons.rocket_launch_rounded,
                color: AppColors.yellow,
                darkColor: AppColors.yellowDark,
                textColor: AppColors.ink,
                height: 66,
                onPressed: () => launchExam(context, 'mixed'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: BigButton(
                      label: 'رياضيات',
                      icon: Icons.calculate_rounded,
                      color: AppColors.teal,
                      darkColor: AppColors.tealDark,
                      onPressed: () => launchExam(context, 'math'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BigButton(
                      label: 'علوم',
                      icon: Icons.science_rounded,
                      color: AppColors.pink,
                      darkColor: const Color(0xFFA0188A),
                      onPressed: () => launchExam(context, 'science'),
                    ),
                  ),
                ],
              ),
              if (d.repeated.isNotEmpty) ...[
                const SizedBox(height: 18),
                _RepeatedErrors(items: d.repeated),
              ],
              const SizedBox(height: 18),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1.25,
                children: [
                  _Tile(
                    title: 'مختبر العلوم',
                    subtitle: 'مجسمات ثلاثية الأبعاد',
                    icon: Icons.biotech_rounded,
                    color: AppColors.primary,
                    onTap: () => _go(const LabScreen()),
                  ),
                  _Tile(
                    title: 'الهروب من الكوكب',
                    subtitle: 'لعبة أسئلة',
                    icon: Icons.public_rounded,
                    color: AppColors.orange,
                    onTap: () => launchExam(context, 'game'),
                  ),
                  _Tile(
                    title: 'دفتر أخطائي',
                    subtitle: d.openMistakes == 0
                        ? 'لا أخطاء مفتوحة'
                        : '${d.openMistakes} أخطاء للمراجعة',
                    icon: Icons.menu_book_rounded,
                    color: AppColors.red,
                    badge: d.openMistakes,
                    onTap: () => _go(const MistakesScreen()),
                  ),
                  _Tile(
                    title: 'التحديات',
                    subtitle: d.claimable == 0
                        ? 'أنجز واربح نقاطا'
                        : '${d.claimable} مكافآت جاهزة',
                    icon: Icons.emoji_events_rounded,
                    color: AppColors.green,
                    badge: d.claimable,
                    onTap: () => _go(const ChallengesScreen()),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Text('مستوى كل مجال', style: tx(22, weight: 800)),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  children: [for (final s in d.domains) _DomainRow(stat: s)],
                ),
              ),
              if (d.recent.isNotEmpty) ...[
                const SizedBox(height: 22),
                Text('آخر نتائجي', style: tx(22, weight: 800)),
                const SizedBox(height: 10),
                for (final a in d.recent) _RecentRow(a: a),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.d, required this.onLogout});

  final Dashboard d;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Mascot(size: 56),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'أهلا يا ${d.firstName}!',
                style: tx(24, weight: 800, height: 1.25),
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                'الصف ${d.grade == 4 ? 'الرابع' : 'الثامن'} • ${d.school}',
                style: tx(14, color: AppColors.muted),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        IconButton(
          tooltip: 'تسجيل الخروج',
          onPressed: onLogout,
          icon: const Icon(Icons.logout_rounded, color: AppColors.muted),
        ),
      ],
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.xp,
    required this.progress,
    required this.toNext,
  });

  final int level;
  final int xp;
  final double progress;
  final int toNext;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.primary,
      border: AppColors.primaryDark,
      child: Row(
        children: [
          Container(
            width: 68,
            height: 68,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.yellow,
              shape: BoxShape.circle,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'المستوى',
                  style: tx(11, weight: 700, color: AppColors.ink, height: 1),
                ),
                Text(
                  '$level',
                  style: tx(30, weight: 900, color: AppColors.ink, height: 1.1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$xp نقطة خبرة',
                  style: tx(20, weight: 800, color: Colors.white),
                ),
                const SizedBox(height: 8),
                BarMeter(
                  value: progress,
                  color: AppColors.yellow,
                  background: const Color(0x40FFFFFF),
                  height: 14,
                ),
                const SizedBox(height: 6),
                Text(
                  'بقي $toNext نقطة للمستوى ${level + 1}',
                  style: tx(14, color: const Color(0xFFDCD6FF)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RepeatedErrors extends StatelessWidget {
  const _RepeatedErrors({required this.items});

  final List<RepeatedError> items;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: const Color(0xFF2A1B0E),
      border: AppColors.orange,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.warning_amber_rounded,
                color: AppColors.orange,
                size: 30,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'تنبيه: أخطاء تتكرر عندك',
                  style: tx(19, weight: 800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final e in items) ...[
            Text(
              '${e.name}: أخطأت ${e.wrong} مرات من آخر ${e.total} إجابات.',
              style: tx(16, weight: 700),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 2, bottom: 10),
              child: Text(
                'نصيحة: ${e.tip}',
                style: tx(15, color: AppColors.muted),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
    this.badge = 0,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: tx(18, weight: 800, height: 1.2)),
                  Text(
                    subtitle,
                    style: tx(13, color: AppColors.muted, height: 1.3),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ],
          ),
          if (badge > 0)
            PositionedDirectional(
              end: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$badge',
                  style: tx(14, weight: 800, color: AppColors.ink, height: 1.2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

Color accuracyColor(int? a) => a == null
    ? AppColors.line
    : (a >= 75
          ? AppColors.green
          : (a >= 50 ? AppColors.yellow : AppColors.red));

class _DomainRow extends StatelessWidget {
  const _DomainRow({required this.stat});

  final DomainStat stat;

  @override
  Widget build(BuildContext context) {
    final a = stat.accuracy;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                stat.subject == 'math'
                    ? Icons.calculate_rounded
                    : Icons.science_rounded,
                size: 20,
                color: AppColors.muted,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(stat.name, style: tx(16, weight: 700))),
              Text(
                a == null ? 'لم تبدأ' : '$a٪',
                style: tx(
                  15,
                  weight: 800,
                  color: a == null ? AppColors.muted : accuracyColor(a),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          BarMeter(value: (a ?? 0) / 100, color: accuracyColor(a), height: 10),
        ],
      ),
    );
  }
}

class _RecentRow extends StatelessWidget {
  const _RecentRow({required this.a});

  final AttemptBrief a;

  @override
  Widget build(BuildContext context) {
    final p = a.percent;
    final isGame = a.subject == 'game';
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              isGame
                  ? Icons.public_rounded
                  : Icons.assignment_turned_in_rounded,
              color: AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    subjectNames[a.subject] ?? a.subject,
                    style: tx(17, weight: 700),
                  ),
                  if (a.finishedAt != null)
                    Text(
                      formatDate(a.finishedAt!),
                      style: tx(13, color: AppColors.muted),
                    ),
                ],
              ),
            ),
            if (isGame)
              Pill(
                a.won == true ? 'نجوت' : 'لم تنج',
                color: a.won == true ? AppColors.green : AppColors.red,
              )
            else if (p != null)
              Pill('${p.round()}٪', color: accuracyColor(p.round())),
          ],
        ),
      ),
    );
  }
}
