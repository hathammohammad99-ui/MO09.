import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/feedback_widgets.dart';
import '../../widgets/mascot.dart';
import '../../widgets/math_text.dart';
import '../../widgets/question_widgets.dart';

/// دفتر الأخطاء: كل سؤال أخطأت فيه مع شرحه، وتستطيع إعادة المحاولة حتى تصححه.
class MistakesScreen extends StatefulWidget {
  const MistakesScreen({super.key});

  @override
  State<MistakesScreen> createState() => _MistakesScreenState();
}

class _MistakesScreenState extends State<MistakesScreen> {
  List<Mistake>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final r = await AppScope.read(context).repo.mistakes();
      if (mounted) setState(() => _items = r);
    } catch (e) {
      if (mounted) setState(() => _error = arabicError(e));
    }
  }

  Future<void> _retry(Mistake m) async {
    final fixed = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => RetryMistakeScreen(mistake: m)),
    );
    if (fixed == true) {
      await _load();
      if (mounted) await AppScope.read(context).reloadQuietly();
    }
  }

  Future<void> _dismiss(Mistake m) async {
    final ok = await confirmDialog(
      context,
      title: 'فهمت هذا الخطأ؟',
      body: 'سيختفي السؤال المقالي من دفتر أخطائك.',
      yes: 'نعم، فهمته',
      no: 'لا',
    );
    if (!ok || !mounted) return;
    final app = AppScope.read(context);
    try {
      await app.repo.dismissEssayMistake(m.question.id);
      await _load();
      await app.reloadQuietly();
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('دفتر أخطائي')),
      body: PageShell(
        child: _error != null
            ? ErrorView(message: _error!, onRetry: _load)
            : items == null
            ? const LoadingView()
            : items.isEmpty
            ? const _Empty()
            : ListView(
                children: [
                  Text(
                    '${items.length} ${items.length == 1 ? 'سؤال' : 'أسئلة'} للمراجعة. صحح الخطأ مرة واحدة ويخرج من الدفتر ويعطيك خبرة.',
                    style: tx(15, color: AppColors.muted),
                  ),
                  const SizedBox(height: 12),
                  for (final m in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _MistakeCard(
                        m: m,
                        onRetry: () => _retry(m),
                        onDismiss: () => _dismiss(m),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Mascot(size: 110, mood: MascotMood.cheer),
          const SizedBox(height: 10),
          Text('دفترك نظيف!', style: tx(24, weight: 800)),
          Text(
            'لا توجد أخطاء مفتوحة. استمر بالتدريب.',
            style: tx(16, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}

class _MistakeCard extends StatelessWidget {
  const _MistakeCard({
    required this.m,
    required this.onRetry,
    required this.onDismiss,
  });

  final Mistake m;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final q = m.question;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Pill(
                q.domainName,
                color: q.subject == 'math' ? AppColors.teal : AppColors.pink,
              ),
              if (m.timesWrong > 1)
                Pill(
                  'أخطأت ${m.timesWrong} مرات',
                  color: AppColors.red,
                  icon: Icons.repeat_rounded,
                ),
            ],
          ),
          const SizedBox(height: 10),
          MathText(q.prompt, style: tx(18, weight: 700, height: 1.7)),
          const SizedBox(height: 12),
          _Labeled(
            label: 'إجابتك',
            color: AppColors.red,
            text: m.givenText.isEmpty ? '—' : m.givenText,
          ),
          if (q.isEssay) ...[
            if (m.essaySummary.isNotEmpty)
              _Labeled(
                label: 'ملاحظة المصحح',
                color: AppColors.orange,
                text: m.essaySummary,
              ),
            _Labeled(
              label: 'الإجابة النموذجية',
              color: AppColors.green,
              text: m.correctText,
            ),
          ] else ...[
            _Labeled(
              label: 'الإجابة الصحيحة',
              color: AppColors.green,
              text: m.correctText,
            ),
            if (m.explanation.isNotEmpty)
              _Labeled(
                label: 'الشرح',
                color: AppColors.primary,
                text: m.explanation,
              ),
          ],
          const SizedBox(height: 10),
          CoachSection(answerId: m.answerId, initial: m.coach),
          const SizedBox(height: 10),
          if (q.isEssay)
            BigButton(
              label: 'فهمت هذا الخطأ',
              icon: Icons.done_all_rounded,
              color: AppColors.green,
              darkColor: AppColors.greenDark,
              height: 50,
              onPressed: onDismiss,
            )
          else
            BigButton(
              label: 'جرب من جديد',
              icon: Icons.replay_rounded,
              height: 50,
              onPressed: onRetry,
            ),
        ],
      ),
    );
  }
}

class _Labeled extends StatelessWidget {
  const _Labeled({
    required this.label,
    required this.color,
    required this.text,
  });

  final String label;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border(right: BorderSide(color: color, width: 5)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: tx(13, weight: 800, color: color)),
            MathText(text, style: tx(16, height: 1.6)),
          ],
        ),
      ),
    );
  }
}

/// إعادة حل سؤال من دفتر الأخطاء. الإجابة الصحيحة تغلق الخطأ وتمنح خبرة.
class RetryMistakeScreen extends StatefulWidget {
  const RetryMistakeScreen({super.key, required this.mistake});

  final Mistake mistake;

  @override
  State<RetryMistakeScreen> createState() => _RetryMistakeScreenState();
}

class _RetryMistakeScreenState extends State<RetryMistakeScreen> {
  int? _selected;
  final _text = TextEditingController();
  bool _busy = false;
  RetryResult? _result;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  String? get _answer {
    if (widget.mistake.question.type == 'mcq') return _selected?.toString();
    final t = _text.text.trim();
    return t.isEmpty ? null : t;
  }

  Future<void> _submit() async {
    final a = _answer;
    if (a == null) return;
    setState(() => _busy = true);
    try {
      final r = await AppScope.read(
        context,
      ).repo.retryMistake(widget.mistake.question.id, a);
      if (mounted) setState(() => _result = r);
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _again() => setState(() {
    _result = null;
    _selected = null;
    _text.clear();
  });

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final q = widget.mistake.question;
    return Scaffold(
      appBar: AppBar(title: const Text('جرب من جديد')),
      body: PageShell(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                children: [
                  QuestionView(
                    question: q,
                    selected: _selected,
                    onSelect: (i) => setState(() => _selected = i),
                    controller: _text,
                    locked: r != null || _busy,
                  ),
                  if (r != null) ...[
                    const SizedBox(height: 16),
                    AppCard(
                      color: (r.isCorrect ? AppColors.green : AppColors.red)
                          .withValues(alpha: 0.08),
                      border: r.isCorrect ? AppColors.green : AppColors.red,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Mascot(
                                size: 44,
                                mood: r.isCorrect
                                    ? MascotMood.cheer
                                    : MascotMood.sad,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  r.isCorrect
                                      ? 'أحسنت! صححت الخطأ'
                                      : 'ما زالت خاطئة، راجع الشرح وحاول',
                                  style: tx(
                                    20,
                                    weight: 800,
                                    color: r.isCorrect
                                        ? AppColors.green
                                        : AppColors.red,
                                  ),
                                ),
                              ),
                              if (r.xp > 0)
                                Pill(
                                  '+${r.xp}',
                                  color: AppColors.yellowDark,
                                  icon: Icons.bolt_rounded,
                                ),
                            ],
                          ),
                          if (!r.isCorrect && r.correctText != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              'الإجابة الصحيحة',
                              style: tx(
                                14,
                                weight: 700,
                                color: AppColors.muted,
                              ),
                            ),
                            MathText(
                              r.correctText!,
                              style: tx(18, weight: 800),
                            ),
                          ],
                          if (r.explanation != null) ...[
                            const SizedBox(height: 10),
                            MathText(r.explanation!, style: tx(16)),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            if (r == null)
              BigButton(
                label: 'تأكيد الإجابة',
                icon: Icons.check_rounded,
                color: AppColors.green,
                darkColor: AppColors.greenDark,
                loading: _busy,
                onPressed: _answer == null ? null : _submit,
              )
            else if (r.isCorrect)
              BigButton(
                label: 'رجوع للدفتر',
                icon: Icons.arrow_back_rounded,
                onPressed: () => Navigator.pop(context, true),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: BigButton(
                      label: 'حاول مرة أخرى',
                      icon: Icons.replay_rounded,
                      onPressed: _again,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: BigButton(
                      label: 'رجوع',
                      color: AppColors.muted,
                      darkColor: AppColors.line,
                      onPressed: () => Navigator.pop(context, false),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
