import 'dart:async';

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
import 'result_screen.dart';

enum _Phase { answering, submitting, feedback, grading, gradeFailed, graded }

/// شاشة الامتحان: سؤال واحد في كل مرة مع تغذية راجعة فورية.
class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.session});

  final ExamSession session;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  int _index = 0;
  int? _selected;
  final _text = TextEditingController();
  final _watch = Stopwatch()..start();
  final _seconds = ValueNotifier<int>(0);
  Timer? _ticker;
  _Phase _phase = _Phase.answering;
  SubmitResult? _result;
  EssayGrade? _grade;
  String? _gradeError;
  bool _finishing = false;

  Question get _q => widget.session.questions[_index];
  bool get _isLast => _index == widget.session.questions.length - 1;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
    _ticker = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _seconds.value = (_watch.elapsedMilliseconds / 1000).floor(),
    );
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _seconds.dispose();
    _text.dispose();
    super.dispose();
  }

  String? get _answer {
    switch (_q.type) {
      case 'mcq':
        return _selected?.toString();
      case 'numeric':
        final t = _text.text.trim();
        return t.isEmpty ? null : t;
      default:
        final t = _text.text.trim();
        return t.length < 15 ? null : t;
    }
  }

  Future<void> _submit() async {
    final a = _answer;
    if (a == null) return;
    final timeMs = _watch.elapsedMilliseconds;
    setState(() => _phase = _Phase.submitting);
    final repo = AppScope.read(context).repo;
    try {
      final r = await repo.submitAnswer(
        attemptId: widget.session.attemptId,
        questionId: _q.id,
        answer: a,
        timeMs: timeMs,
      );
      if (!mounted) return;
      _result = r;
      if (r.pending) {
        setState(() => _phase = _Phase.grading);
        await _runGrading();
      } else {
        setState(() => _phase = _Phase.feedback);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _phase = _Phase.answering);
      showMessage(context, arabicError(e), error: true);
    }
  }

  Future<void> _runGrading() async {
    final repo = AppScope.read(context).repo;
    setState(() {
      _phase = _Phase.grading;
      _gradeError = null;
    });
    try {
      final g = await repo.gradeEssay(_result!.answerId);
      if (!mounted) return;
      setState(() {
        _grade = g;
        _phase = _Phase.graded;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _gradeError = arabicError(e);
        _phase = _Phase.gradeFailed;
      });
    }
  }

  Future<void> _next() async {
    if (_isLast) {
      await _finish();
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _text.clear();
      _result = null;
      _grade = null;
      _gradeError = null;
      _phase = _Phase.answering;
    });
    _watch
      ..reset()
      ..start();
    _seconds.value = 0;
  }

  Future<void> _finish() async {
    setState(() => _finishing = true);
    final nav = Navigator.of(context);
    try {
      final summary = await AppScope.read(
        context,
      ).repo.finishAttempt(widget.session.attemptId);
      if (!mounted) return;
      nav.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => ResultScreen(summary: summary)),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _finishing = false);
        showMessage(context, arabicError(e), error: true);
      }
    }
  }

  Future<void> _confirmExit() async {
    final ok = await confirmDialog(
      context,
      title: 'الخروج من الامتحان؟',
      body: 'إجاباتك السابقة محفوظة، لكن الامتحان لن يكتمل ولن تظهر نتيجته.',
      yes: 'خروج',
      no: 'أكمل',
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.session.questions.length;
    final locked = _phase != _Phase.answering;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        body: PageShell(
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: _confirmExit,
                    tooltip: 'خروج',
                    icon: const Icon(Icons.close_rounded, size: 28),
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Text(
                          'سؤال ${_index + 1} من $total',
                          style: tx(15, weight: 700, color: AppColors.muted),
                        ),
                        const SizedBox(height: 4),
                        BarMeter(
                          value:
                              (_index +
                                  (_phase == _Phase.answering ||
                                          _phase == _Phase.submitting
                                      ? 0
                                      : 1)) /
                              total,
                          color: AppColors.teal,
                          height: 12,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ValueListenableBuilder<int>(
                    valueListenable: _seconds,
                    builder: (_, s, _) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.line, width: 2),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.timer_rounded,
                            size: 18,
                            color: AppColors.muted,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}',
                            style: tx(15, weight: 800, height: 1.2),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Expanded(
                child: SingleChildScrollView(
                  key: ValueKey('q$_index'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuestionView(
                        question: _q,
                        selected: _selected,
                        onSelect: (i) => setState(() => _selected = i),
                        controller: _text,
                        locked: locked,
                        correctIndex: _phase == _Phase.feedback
                            ? _result?.correctIndex
                            : null,
                      ),
                      const SizedBox(height: 16),
                      _feedback(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              _bottomButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _feedback() {
    switch (_phase) {
      case _Phase.feedback:
        final r = _result!;
        return _AnswerFeedback(result: r, question: _q);
      case _Phase.grading:
        return const AppCard(
          child: Row(
            children: [
              SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(strokeWidth: 4),
              ),
              SizedBox(width: 14),
              Expanded(child: Text('المصحح الذكي يقرأ إجابتك الآن...')),
            ],
          ),
        );
      case _Phase.gradeFailed:
        return AppCard(
          border: AppColors.orange,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(_gradeError ?? 'تعذر التصحيح.', style: tx(16)),
              const SizedBox(height: 4),
              Text(
                'إجابتك محفوظة. تستطيع إعادة المحاولة الآن أو المتابعة وتصحيحها لاحقا من صفحة النتيجة.',
                style: tx(14, color: AppColors.muted),
              ),
              const SizedBox(height: 10),
              BigButton(
                label: 'أعد التصحيح',
                icon: Icons.refresh_rounded,
                color: AppColors.orange,
                darkColor: const Color(0xFFCC6A1F),
                height: 48,
                onPressed: _runGrading,
              ),
            ],
          ),
        );
      case _Phase.graded:
        final g = _grade!;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            EssayFeedbackCard(grade: g),
            if (!g.isFull) ...[
              const SizedBox(height: 12),
              CoachSection(answerId: _result!.answerId),
            ],
          ],
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _bottomButton() {
    switch (_phase) {
      case _Phase.answering:
      case _Phase.submitting:
        return BigButton(
          label: 'تأكيد الإجابة',
          icon: Icons.check_rounded,
          color: AppColors.green,
          darkColor: AppColors.greenDark,
          loading: _phase == _Phase.submitting,
          onPressed: _answer == null ? null : _submit,
        );
      case _Phase.grading:
        return const BigButton(
          label: 'جاري التصحيح...',
          onPressed: null,
          loading: true,
        );
      default:
        return BigButton(
          label: _isLast ? 'إنهاء الامتحان' : 'السؤال التالي',
          icon: _isLast ? Icons.flag_rounded : Icons.arrow_back_rounded,
          loading: _finishing,
          onPressed: _next,
        );
    }
  }
}

class _AnswerFeedback extends StatelessWidget {
  const _AnswerFeedback({required this.result, required this.question});

  final SubmitResult result;
  final Question question;

  @override
  Widget build(BuildContext context) {
    final ok = result.isCorrect;
    final color = ok ? AppColors.green : AppColors.red;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          color: color.withValues(alpha: 0.08),
          border: color,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Mascot(
                    size: 44,
                    mood: ok ? MascotMood.cheer : MascotMood.sad,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      ok ? 'أحسنت! إجابة صحيحة' : 'ليست الإجابة الصحيحة',
                      style: tx(21, weight: 800, color: color),
                    ),
                  ),
                  if (result.xp > 0)
                    Pill(
                      '+${result.xp}',
                      color: AppColors.yellowDark,
                      icon: Icons.bolt_rounded,
                    ),
                ],
              ),
              if (!ok && result.correctAnswerText != null) ...[
                const SizedBox(height: 12),
                Text(
                  'الإجابة الصحيحة',
                  style: tx(14, weight: 700, color: AppColors.muted),
                ),
                MathText(result.correctAnswerText!, style: tx(19, weight: 800)),
              ],
              if (result.explanation != null) ...[
                const SizedBox(height: 12),
                Text(
                  'الشرح',
                  style: tx(14, weight: 700, color: AppColors.muted),
                ),
                MathText(result.explanation!, style: tx(17)),
              ],
            ],
          ),
        ),
        if (!ok) ...[
          const SizedBox(height: 12),
          CoachSection(answerId: result.answerId),
        ],
      ],
    );
  }
}
