import 'package:flutter/material.dart';

/// نص يعرض ما بين علامتي $ كتعبير رياضي: الكسور تعرض بخط وسطي، والأس مرفوعا،
/// والأرقام والرموز من اليسار إلى اليمين حتى لا تنعكس داخل النص العربي.
class MathText extends StatelessWidget {
  const MathText(this.text, {super.key, required this.style, this.textAlign});

  final String text;
  final TextStyle style;
  final TextAlign? textAlign;

  static final RegExp _token = RegExp(
    r'(\d+(?:\.\d+)?|[A-Za-z]+)/(\d+(?:\.\d+)?|[A-Za-z]+)|\^(\d+|[A-Za-z])',
  );

  @override
  Widget build(BuildContext context) {
    final parts = text.split(r'$');
    final spans = <InlineSpan>[];
    for (var i = 0; i < parts.length; i++) {
      final p = parts[i];
      if (p.isEmpty) continue;
      if (i.isOdd && i < parts.length - 1) {
        spans.add(
          WidgetSpan(alignment: PlaceholderAlignment.middle, child: _math(p)),
        );
      } else {
        spans.add(TextSpan(text: p));
      }
    }
    return Text.rich(
      TextSpan(style: style, children: spans),
      textAlign: textAlign,
    );
  }

  Widget _math(String expr) {
    final children = <InlineSpan>[];
    var last = 0;
    final small = style.copyWith(fontSize: (style.fontSize ?? 18) * 0.62);
    for (final m in _token.allMatches(expr)) {
      if (m.start > last)
        children.add(TextSpan(text: expr.substring(last, m.start)));
      if (m.group(1) != null) {
        children.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: IntrinsicWidth(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      m.group(1)!,
                      style: style.copyWith(height: 1.1),
                      textAlign: TextAlign.center,
                    ),
                    Container(height: 2, color: style.color),
                    Text(
                      m.group(2)!,
                      style: style.copyWith(height: 1.1),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      } else {
        children.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.top,
            child: Text(m.group(3)!, style: small.copyWith(height: 1.0)),
          ),
        );
      }
      last = m.end;
    }
    if (last < expr.length) children.add(TextSpan(text: expr.substring(last)));
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Text.rich(
        TextSpan(style: style, children: children),
        textDirection: TextDirection.ltr,
      ),
    );
  }
}
