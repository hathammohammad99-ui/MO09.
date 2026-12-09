// فحص مدخلات التسجيل. ترجع null إذا كانت القيمة سليمة، وإلا رسالة عربية.

final RegExp _word = RegExp(r"^[\p{L}\p{M}][\p{L}\p{M}'’\-]*$", unicode: true);
final RegExp _email = RegExp(
  r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$',
);

String normalizeName(String v) => v.trim().replaceAll(RegExp(r'\s+'), ' ');

String? validateFullName(String? v) {
  final name = normalizeName(v ?? '');
  if (name.isEmpty) return 'اكتب اسمك الثلاثي.';
  final words = name.split(' ');
  if (words.length < 3)
    return 'اكتب الاسم الثلاثي كاملا: اسمك واسم أبيك واسم جدك.';
  if (words.any((w) => w.length < 2 || !_word.hasMatch(w)))
    return 'الاسم يجب أن يحتوي على حروف فقط.';
  if (name.length > 100) return 'الاسم طويل جدا.';
  return null;
}

String? validateSchool(String? v) {
  final s = (v ?? '').trim();
  if (s.length < 2) return 'اكتب اسم مدرستك.';
  if (s.length > 100) return 'اسم المدرسة طويل جدا.';
  return null;
}

String? validateEmail(String? v) {
  final s = (v ?? '').trim();
  if (s.isEmpty) return 'اكتب الإيميل.';
  if (!_email.hasMatch(s)) return 'الإيميل غير صحيح. مثال: name@gmail.com';
  return null;
}

String? validatePassword(String? v) {
  final s = v ?? '';
  if (s.isEmpty) return 'اكتب كلمة السر.';
  if (s.length < 6) return 'كلمة السر قصيرة. استعمل 6 أحرف أو أرقام على الأقل.';
  if (s.length > 72) return 'كلمة السر طويلة جدا.';
  return null;
}

String? validateCode(String? v) {
  final s = (v ?? '').trim();
  if (!RegExp(r'^\d{6,8}$').hasMatch(s))
    return 'الكود أرقام فقط، من 6 إلى 8 أرقام.';
  return null;
}
