import 'package:flutter/material.dart';

import '../core/theme.dart';

/// زر كبير بحافة سفلية يعطي إحساس الضغط (مناسب للأطفال).
class BigButton extends StatefulWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = AppColors.primary,
    this.darkColor = AppColors.primaryDark,
    this.icon,
    this.loading = false,
    this.expand = true,
    this.textColor = AppColors.ink,
    this.height = 58,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color darkColor;
  final IconData? icon;
  final bool loading;
  final bool expand;
  final Color textColor;
  final double height;

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null && !widget.loading;
    final face = enabled ? widget.color : AppColors.line;
    final edge = enabled ? widget.darkColor : AppColors.cardAlt;
    final fg = enabled ? widget.textColor : AppColors.muted;
    final lift = _down || !enabled ? 0.0 : 5.0;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _down = true) : null,
        onTapCancel: () => setState(() => _down = false),
        onTapUp: (_) => setState(() => _down = false),
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          height: widget.height,
          margin: EdgeInsets.only(top: 5 - lift, bottom: lift == 0 ? 0 : 0),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          width: widget.expand ? double.infinity : null,
          decoration: BoxDecoration(
            color: face,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(color: edge, offset: Offset(0, lift)),
              if (enabled)
                BoxShadow(
                  color: widget.color.withValues(alpha: _down ? 0.25 : 0.5),
                  blurRadius: 22,
                  offset: Offset(0, lift + 2),
                ),
            ],
          ),
          child: Row(
            mainAxisSize: widget.expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (widget.loading)
                SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 3, color: fg),
                )
              else ...[
                if (widget.icon != null) ...[
                  Icon(widget.icon, color: fg, size: 26),
                  const SizedBox(width: 10),
                ],
                Flexible(
                  child: Text(
                    widget.label,
                    style: tx(19, weight: 800, color: fg),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// بطاقة داكنة مدورة بحدود وتوهج نيون خفيف.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color = AppColors.card,
    this.border,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border ?? AppColors.line, width: 2),
        boxShadow: [
          BoxShadow(
            color: (border ?? AppColors.primary).withValues(alpha: 0.16),
            blurRadius: 18,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

/// شارة صغيرة ملونة.
class Pill extends StatelessWidget {
  const Pill(this.text, {super.key, this.color = AppColors.primary, this.icon});

  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
          ],
          Text(text, style: tx(14, weight: 700, color: color, height: 1.3)),
        ],
      ),
    );
  }
}

/// شريط تقدم بزوايا مدورة.
class BarMeter extends StatelessWidget {
  const BarMeter({
    super.key,
    required this.value,
    this.color = AppColors.teal,
    this.height = 14,
    this.background = AppColors.line,
  });

  final double value;
  final Color color;
  final double height;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Stack(
        children: [
          Container(height: height, color: background),
          FractionallySizedBox(
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(height: height, color: color),
          ),
        ],
      ),
    );
  }
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label = 'جاري التحميل...'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(strokeWidth: 5, color: AppColors.teal),
          const SizedBox(height: 16),
          Text(label, style: tx(17, color: AppColors.muted)),
        ],
      ),
    );
  }
}

class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 64,
              color: AppColors.muted,
            ),
            const SizedBox(height: 14),
            Text(message, style: tx(18), textAlign: TextAlign.center),
            const SizedBox(height: 18),
            BigButton(
              label: 'إعادة المحاولة',
              onPressed: onRetry,
              icon: Icons.refresh_rounded,
              expand: false,
            ),
          ],
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, String text, {bool error = false}) {
  final m = ScaffoldMessenger.of(context);
  m.hideCurrentSnackBar();
  m.showSnackBar(
    SnackBar(
      content: Row(
        children: [
          Icon(
            error ? Icons.error_outline_rounded : Icons.check_circle_rounded,
            color: error ? AppColors.pink : AppColors.green,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
      duration: const Duration(seconds: 4),
    ),
  );
}

Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  String yes = 'نعم',
  String no = 'لا',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(c, false),
          child: Text(no, style: tx(17, weight: 700, color: AppColors.muted)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(c, true),
          child: Text(
            yes,
            style: tx(17, weight: 800, color: AppColors.primary),
          ),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// صفحة بخلفية متدرجة ناعمة وعرض محدود يناسب الشاشات الكبيرة.
class PageShell extends StatelessWidget {
  const PageShell({
    super.key,
    required this.child,
    this.maxWidth = 760,
    this.padding = const EdgeInsets.fromLTRB(18, 8, 18, 28),
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF14104A), AppColors.bg],
        ),
      ),
      child: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

String formatDuration(int ms) {
  final s = (ms / 1000).round();
  if (s < 60) return '$s ث';
  final m = s ~/ 60;
  final r = s % 60;
  return r == 0 ? '$m د' : '$m د و$r ث';
}

String formatDate(DateTime d) {
  const months = [
    'كانون الثاني',
    'شباط',
    'آذار',
    'نيسان',
    'أيار',
    'حزيران',
    'تموز',
    'آب',
    'أيلول',
    'تشرين الأول',
    'تشرين الثاني',
    'كانون الأول',
  ];
  return '${d.day} ${months[d.month - 1]}';
}
