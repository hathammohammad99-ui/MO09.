import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme.dart';

/// خلفية فضاء ليلية بنجوم ثابتة (تستعمل في الترحيب واللعبة).
class SpaceBackground extends StatelessWidget {
  const SpaceBackground({super.key, required this.child, this.seed = 7});

  final Widget child;
  final int seed;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1B1464), Color(0xFF3A2A9C), Color(0xFF6C4DF6)],
        ),
      ),
      child: CustomPaint(painter: _StarsPainter(seed), child: child),
    );
  }
}

class _StarsPainter extends CustomPainter {
  _StarsPainter(this.seed);
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(seed);
    final p = Paint()..color = Colors.white;
    for (var i = 0; i < 70; i++) {
      p.color = Colors.white.withValues(alpha: 0.3 + r.nextDouble() * 0.7);
      canvas.drawCircle(
        Offset(r.nextDouble() * size.width, r.nextDouble() * size.height),
        0.8 + r.nextDouble() * 1.8,
        p,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StarsPainter old) => old.seed != seed;
}

/// الصاروخ الودود "رحلة": شخصية التطبيق.
class Mascot extends StatelessWidget {
  const Mascot({super.key, this.size = 120, this.mood = MascotMood.happy});

  final double size;
  final MascotMood mood;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size * 1.25,
      child: CustomPaint(painter: _RocketPainter(mood)),
    );
  }
}

enum MascotMood { happy, cheer, sad }

class _RocketPainter extends CustomPainter {
  _RocketPainter(this.mood);
  final MascotMood mood;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final cx = w / 2;

    // اللهب
    final flame = Path()
      ..moveTo(cx - w * 0.14, h * 0.78)
      ..quadraticBezierTo(cx, h * 1.08, cx + w * 0.14, h * 0.78)
      ..close();
    canvas.drawPath(flame, Paint()..color = AppColors.orange);
    final flame2 = Path()
      ..moveTo(cx - w * 0.07, h * 0.78)
      ..quadraticBezierTo(cx, h * 0.97, cx + w * 0.07, h * 0.78)
      ..close();
    canvas.drawPath(flame2, Paint()..color = AppColors.yellow);

    // الزعانف
    final fin = Paint()..color = AppColors.pink;
    final left = Path()
      ..moveTo(cx - w * 0.26, h * 0.5)
      ..lineTo(cx - w * 0.46, h * 0.8)
      ..lineTo(cx - w * 0.2, h * 0.74)
      ..close();
    final right = Path()
      ..moveTo(cx + w * 0.26, h * 0.5)
      ..lineTo(cx + w * 0.46, h * 0.8)
      ..lineTo(cx + w * 0.2, h * 0.74)
      ..close();
    canvas.drawPath(left, fin);
    canvas.drawPath(right, fin);

    // الجسم
    final body = Path()
      ..moveTo(cx, h * 0.02)
      ..cubicTo(
        cx + w * 0.42,
        h * 0.2,
        cx + w * 0.3,
        h * 0.62,
        cx + w * 0.22,
        h * 0.8,
      )
      ..lineTo(cx - w * 0.22, h * 0.8)
      ..cubicTo(cx - w * 0.3, h * 0.62, cx - w * 0.42, h * 0.2, cx, h * 0.02)
      ..close();
    canvas.drawPath(body, Paint()..color = Colors.white);
    canvas.drawPath(
      body,
      Paint()
        ..color = AppColors.primaryDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = w * 0.035,
    );

    // رأس ملون
    final cap = Path()
      ..moveTo(cx, h * 0.02)
      ..cubicTo(
        cx + w * 0.2,
        h * 0.09,
        cx + w * 0.3,
        h * 0.17,
        cx + w * 0.32,
        h * 0.24,
      )
      ..lineTo(cx - w * 0.32, h * 0.24)
      ..cubicTo(cx - w * 0.3, h * 0.17, cx - w * 0.2, h * 0.09, cx, h * 0.02)
      ..close();
    canvas.drawPath(cap, Paint()..color = AppColors.red);

    // النافذة والوجه
    final win = Offset(cx, h * 0.42);
    canvas.drawCircle(win, w * 0.2, Paint()..color = AppColors.primaryDark);
    canvas.drawCircle(win, w * 0.165, Paint()..color = const Color(0xFFBFE6FF));
    final eye = Paint()..color = AppColors.night;
    canvas.drawCircle(win + Offset(-w * 0.065, -w * 0.02), w * 0.025, eye);
    canvas.drawCircle(win + Offset(w * 0.065, -w * 0.02), w * 0.025, eye);
    final mouth = Paint()
      ..color = AppColors.night
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.022
      ..strokeCap = StrokeCap.round;
    final m = Path();
    switch (mood) {
      case MascotMood.happy:
        m
          ..moveTo(win.dx - w * 0.06, win.dy + w * 0.045)
          ..quadraticBezierTo(
            win.dx,
            win.dy + w * 0.11,
            win.dx + w * 0.06,
            win.dy + w * 0.045,
          );
      case MascotMood.cheer:
        m
          ..moveTo(win.dx - w * 0.07, win.dy + w * 0.04)
          ..quadraticBezierTo(
            win.dx,
            win.dy + w * 0.15,
            win.dx + w * 0.07,
            win.dy + w * 0.04,
          )
          ..close();
      case MascotMood.sad:
        m
          ..moveTo(win.dx - w * 0.06, win.dy + w * 0.09)
          ..quadraticBezierTo(
            win.dx,
            win.dy + w * 0.04,
            win.dx + w * 0.06,
            win.dy + w * 0.09,
          );
    }
    canvas.drawPath(
      m,
      mood == MascotMood.cheer ? (Paint()..color = AppColors.night) : mouth,
    );
    // خدود
    final cheek = Paint()..color = AppColors.pink.withValues(alpha: 0.55);
    canvas.drawCircle(win + Offset(-w * 0.115, w * 0.04), w * 0.028, cheek);
    canvas.drawCircle(win + Offset(w * 0.115, w * 0.04), w * 0.028, cheek);
  }

  @override
  bool shouldRepaint(covariant _RocketPainter old) => old.mood != mood;
}

/// نجوم التقييم بحسب النسبة المئوية.
class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.percent, this.size = 44});

  final double percent;
  final double size;

  int get stars =>
      percent >= 85 ? 3 : (percent >= 60 ? 2 : (percent >= 30 ? 1 : 0));

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Icon(
            i < stars ? Icons.star_rounded : Icons.star_outline_rounded,
            size: size * (i == 1 ? 1.25 : 1.0),
            color: i < stars ? AppColors.yellow : AppColors.line,
          ),
      ],
    );
  }
}
