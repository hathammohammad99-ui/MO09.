import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/models.dart';
import '../core/theme.dart';
import 'common.dart';
import 'math_text.dart';
import 'model_box.dart';

const List<String> choiceLetters = ['أ', 'ب', 'ج', 'د'];

String questionTypeLabel(String type) => switch (type) {
  'mcq' => 'اختيار من متعدد',
  'numeric' => 'إجابة رقمية',
  _ => 'إجابة مقالية',
};

/// عرض السؤال ومجسمه وحقل الإجابة. لا يعرف شيئا عن الخادم؛ الشاشة الأم تتحكم بالحالة.
class QuestionView extends StatelessWidget {
  const QuestionView({
    super.key,
    required this.question,
    required this.selected,
    required this.onSelect,
    required this.controller,
    required this.locked,
    this.correctIndex,
    this.showModel = true,
    this.compact = false,
  });

  final Question question;
  final int? selected;
  final ValueChanged<int> onSelect;
  final TextEditingController controller;
  final bool locked;

  /// بعد كشف الإجابة: رقم الخيار الصحيح ليلون بالأخضر والخطأ المختار بالأحمر.
  final int? correctIndex;
  final bool showModel;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final q = question;
    return Column(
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
            Pill(questionTypeLabel(q.type), color: AppColors.primary),
            if (q.isEssay)
              Pill(
                '${q.points} علامتان',
                color: AppColors.yellowDark,
                icon: Icons.star_rounded,
              ),
          ],
        ),
        const SizedBox(height: 14),
        MathText(
          q.prompt,
          style: tx(compact ? 19 : 21, weight: 700, height: 1.7),
        ),
        if (showModel && q.model3d != null) ...[
          const SizedBox(height: 14),
          ModelBox(
            modelKey: q.model3d!,
            examMode: true,
            height: compact ? 240 : 300,
          ),
        ],
        const SizedBox(height: 18),
        if (q.type == 'mcq')
          for (var i = 0; i < q.choices.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _Choice(
                letter: choiceLetters[i],
                text: q.choices[i],
                state: _stateOf(i),
                onTap: locked ? null : () => onSelect(i),
              ),
            )
        else if (q.type == 'numeric')
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  enabled: !locked,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'[0-9٠-٩.,٫\-−/ ]'),
                    ),
                  ],
                  style: tx(26, weight: 800),
                  decoration: const InputDecoration(hintText: 'اكتب الرقم هنا'),
                ),
              ),
              if (q.unit != null) ...[
                const SizedBox(width: 12),
                Text(
                  q.unit!,
                  style: tx(20, weight: 700, color: AppColors.muted),
                ),
              ],
            ],
          )
        else
          TextField(
            controller: controller,
            enabled: !locked,
            minLines: 5,
            maxLines: 10,
            maxLength: 1200,
            keyboardType: TextInputType.multiline,
            style: tx(18),
            decoration: const InputDecoration(
              hintText: 'اكتب إجابتك مع الشرح. اكتب جملا كاملة.',
            ),
          ),
      ],
    );
  }

  _ChoiceState _stateOf(int i) {
    if (correctIndex != null) {
      if (i == correctIndex) return _ChoiceState.correct;
      if (i == selected) return _ChoiceState.wrong;
      return _ChoiceState.idle;
    }
    return i == selected ? _ChoiceState.selected : _ChoiceState.idle;
  }
}

enum _ChoiceState { idle, selected, correct, wrong }

class _Choice extends StatelessWidget {
  const _Choice({
    required this.letter,
    required this.text,
    required this.state,
    required this.onTap,
  });

  final String letter;
  final String text;
  final _ChoiceState state;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final (border, fill, badge, badgeText) = switch (state) {
      _ChoiceState.idle => (
        AppColors.line,
        AppColors.card,
        AppColors.cardAlt,
        AppColors.muted,
      ),
      _ChoiceState.selected => (
        AppColors.teal,
        const Color(0xFF0B2D47),
        AppColors.teal,
        AppColors.ink,
      ),
      _ChoiceState.correct => (
        AppColors.green,
        const Color(0xFF0A3320),
        AppColors.green,
        AppColors.ink,
      ),
      _ChoiceState.wrong => (
        AppColors.red,
        const Color(0xFF3A1020),
        AppColors.red,
        AppColors.ink,
      ),
    };
    return Semantics(
      button: true,
      selected: state == _ChoiceState.selected,
      label: 'الخيار $letter: $text',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: 2.5),
            boxShadow: state == _ChoiceState.idle ? null : neonGlow(border, blur: 16, alpha: 0.4),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: badge, shape: BoxShape.circle),
                child: state == _ChoiceState.correct
                    ? const Icon(Icons.check_rounded, color: AppColors.ink)
                    : state == _ChoiceState.wrong
                    ? const Icon(Icons.close_rounded, color: AppColors.ink)
                    : Text(
                        letter,
                        style: tx(
                          18,
                          weight: 800,
                          color: badgeText,
                          height: 1.2,
                        ),
                      ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: MathText(text, style: tx(19, weight: 600, height: 1.5)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
