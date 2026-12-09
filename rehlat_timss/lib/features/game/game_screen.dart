import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';
import '../../widgets/mascot.dart';
import '../../widgets/math_text.dart';
import '../exam/result_screen.dart';
import '../../widgets/question_widgets.dart';

/// عدد الإجابات الصحيحة اللازمة للهروب، ومحاولات الخطأ المسموحة (الدروع).
const int escapeTarget = 7;
const int maxShields = 3;

/// لعبة "الهروب من الكوكب": كل إجابة صحيحة ترفع الصاروخ، وكل خطأ يكسر درعا.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.session});

  final ExamSession session;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  int _index = 0;
  int? _selected;
  int _correct = 0;
  int _wrong = 0;
  bool _busy = false;
  bool _finishing = false;
  SubmitResult? _result;
  final _unused = TextEditingController();
  final _watch = Stopwatch()..start();

  Question get _q => widget.session.questions[_index];
  bool get _over =>
      _correct >= escapeTarget ||
      _wrong >= maxShields ||
      _index == widget.session.questions.length - 1;

  @override
  void dispose() {
    _unused.dispose();
    super.dispose();
  }

  Future<void> _choose(int i) async {
    if (_busy || _result != null) return;
    final timeMs = _watch.elapsedMilliseconds;
    setState(() {
      _selected = i;
      _busy = true;
    });
    try {
      final r = await AppScope.read(context).repo.submitAnswer(
        attemptId: widget.session.attemptId,
        questionId: _q.id,
        answer: '$i',
        timeMs: timeMs,
      );
      if (!mounted) return;
      setState(() {
        _result = r;
        if (r.isCorrect) {
          _correct++;
        } else {
          _wrong++;
        }
      });
    } catch (e) {
      if (mounted) {
        setState(() => _selected = null);
        showMessage(context, arabicError(e), error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _next() async {
    if (_over) {
      await _finish();
      return;
    }
    setState(() {
      _index++;
      _selected = null;
      _result = null;
    });
    _watch
      ..reset()
      ..start();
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

  Future<void> _exit() async {
    final ok = await confirmDialog(
      context,
      title: 'الخروج من اللعبة؟',
      body: 'ستخسر تقدمك في هذه الجولة.',
      yes: 'خروج',
      no: 'أكمل',
    );
    if (ok && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final r = _result;
    final won = _correct >= escapeTarget;
    final lost = _wrong >= maxShields;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit();
      },
      child: Scaffold(
        backgroundColor: AppColors.night,
        body: SpaceBackground(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          IconButton(
                            onPressed: _exit,
                            tooltip: 'خروج',
                            icon: const Icon(
                              Icons.close_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'الهروب من الكوكب',
                              style: tx(20, weight: 800, color: Colors.white),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          _Shields(left: maxShields - _wrong),
                        ],
                      ),
                      _Sky(correct: _correct, shake: _wrong),
                      const SizedBox(height: 10),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.card,
                            borderRadius: BorderRadius.circular(26),
                            border: Border.all(color: AppColors.teal, width: 2),
                            boxShadow: neonGlow(AppColors.teal, blur: 24, alpha: 0.3),
                          ),
                          padding: const EdgeInsets.all(16),
                          child: SingleChildScrollView(
                            key: ValueKey('g$_index'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                QuestionView(
                                  question: _q,
                                  selected: _selected,
                                  onSelect: _choose,
                                  controller: _unused,
                                  locked: _busy || r != null,
                                  correctIndex: r?.correctIndex,
                                  compact: true,
                                ),
                                if (r != null) ...[
                                  const SizedBox(height: 12),
                                  _Verdict(result: r, won: won, lost: lost),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (r != null)
                        BigButton(
                          label: won
                              ? 'انطلق للنتيجة'
                              : (lost
                                    ? 'عرض النتيجة'
                                    : (_over
                                          ? 'إنهاء اللعبة'
                                          : 'السؤال التالي')),
                          icon: _over
                              ? Icons.flag_rounded
                              : Icons.arrow_back_rounded,
                          color: AppColors.yellow,
                          darkColor: AppColors.yellowDark,
                          textColor: AppColors.ink,
                          loading: _finishing,
                          onPressed: _next,
                        )
                      else
                        Text(
                          'اختر الإجابة الصحيحة لترفع الصاروخ',
                          style: tx(15, color: Colors.white70),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Shields extends StatelessWidget {
  const _Shields({required this.left});

  final int left;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < maxShields; i++)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Icon(
              i < left ? Icons.shield_rounded : Icons.shield_outlined,
              color: i < left ? AppColors.teal : Colors.white38,
              size: 28,
            ),
          ),
      ],
    );
  }
}

/// سماء اللعبة: الصاروخ يرتفع بحسب الإجابات الصحيحة من الكوكب نحو النجوم.
class _Sky extends StatelessWidget {
  const _Sky({required this.correct, required this.shake});

  final int correct;
  final int shake;

  @override
  Widget build(BuildContext context) {
    const h = 150.0;
    const rocket = 64.0;
    final progress = (correct / escapeTarget).clamp(0.0, 1.0);
    return SizedBox(
      height: h,
      child: LayoutBuilder(
        builder: (context, c) {
          final bottom = 16 + progress * (h - rocket * 1.25 - 26);
          return Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Positioned(
                bottom: -90,
                child: Container(
                  width: c.maxWidth * 0.9,
                  height: 140,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Color(0xFFFF8A3D), Color(0xFFB4452B)],
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 4,
                right: 12,
                child: _Goal(done: correct >= escapeTarget),
              ),
              AnimatedPositioned(
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutBack,
                bottom: bottom,
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(shake),
                  tween: Tween(begin: shake == 0 ? 0 : 1, end: 0),
                  duration: const Duration(milliseconds: 450),
                  builder: (_, t, child) => Transform.translate(
                    offset: Offset((t * 14) * (t > 0.5 ? 1 : -1), 0),
                    child: child,
                  ),
                  child: Mascot(
                    size: rocket,
                    mood: correct >= escapeTarget
                        ? MascotMood.cheer
                        : MascotMood.happy,
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                left: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black38,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    '$correct / $escapeTarget',
                    style: tx(
                      16,
                      weight: 800,
                      color: Colors.white,
                      height: 1.2,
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

class _Goal extends StatelessWidget {
  const _Goal({required this.done});

  final bool done;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.stars_rounded,
          color: done ? AppColors.yellow : Colors.white54,
          size: 26,
        ),
        const SizedBox(width: 4),
        Text(
          'الهدف: $escapeTarget صحيحة',
          style: tx(13, weight: 700, color: Colors.white70, height: 1.2),
        ),
      ],
    );
  }
}

class _Verdict extends StatelessWidget {
  const _Verdict({required this.result, required this.won, required this.lost});

  final SubmitResult result;
  final bool won;
  final bool lost;

  @override
  Widget build(BuildContext context) {
    final ok = result.isCorrect;
    final color = ok ? AppColors.green : AppColors.red;
    final headline = won
        ? 'وصلت إلى الفضاء! هربت من الكوكب'
        : (lost
              ? 'انكسرت الدروع كلها'
              : (ok ? 'صحيح! الصاروخ يرتفع' : 'خطأ! انكسر درع'));
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(headline, style: tx(19, weight: 800, color: color)),
          if (!ok && result.correctAnswerText != null) ...[
            const SizedBox(height: 6),
            Text(
              'الإجابة الصحيحة',
              style: tx(13, weight: 700, color: AppColors.muted),
            ),
            MathText(result.correctAnswerText!, style: tx(17, weight: 800)),
          ],
          if (result.explanation != null) ...[
            const SizedBox(height: 6),
            MathText(result.explanation!, style: tx(15)),
          ],
        ],
      ),
    );
  }
}
