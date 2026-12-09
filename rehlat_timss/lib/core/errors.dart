import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

/// خطأ مفهوم للطالب بالعربية.
class AppException implements Exception {
  AppException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// يحول أي خطأ تقني إلى رسالة عربية بسيطة.
String arabicError(Object e) {
  if (e is AppException) return e.message;
  if (e is AuthApiException || e is AuthException) {
    final m = (e as AuthException).message.toLowerCase();
    final code = (e is AuthApiException) ? (e.code ?? '') : '';
    if (code == 'email_not_confirmed' || m.contains('email not confirmed')) {
      return 'لم يتم تأكيد الإيميل بعد. أدخل الكود الذي وصلك.';
    }
    if (code == 'invalid_credentials' || m.contains('invalid login')) {
      return 'الإيميل أو كلمة السر غير صحيحة.';
    }
    if (code == 'user_already_exists' || m.contains('already registered')) {
      return 'هذا الإيميل مسجل من قبل. جرب تسجيل الدخول.';
    }
    if (code == 'weak_password' || m.contains('password')) {
      return 'كلمة السر ضعيفة. استعمل 6 أحرف أو أرقام على الأقل.';
    }
    if (code == 'over_email_send_rate_limit' ||
        code == 'over_request_rate_limit' ||
        m.contains('rate limit') ||
        m.contains('too many')) {
      return 'محاولات كثيرة. انتظر دقيقة ثم أعد المحاولة.';
    }
    if (code == 'otp_expired' ||
        m.contains('expired') ||
        m.contains('invalid') && m.contains('token')) {
      return 'الكود غير صحيح أو انتهت صلاحيته. اطلب كودا جديدا.';
    }
    if (m.contains('database error saving new user')) {
      return 'بيانات التسجيل غير مكتملة. تأكد من الاسم الثلاثي والصف والمدرسة.';
    }
    return 'تعذر إتمام العملية. حاول مرة أخرى.';
  }
  if (e is PostgrestException) {
    final m = e.message;
    const map = {
      'not_authenticated': 'سجل الدخول أولا.',
      'not_student': 'هذه الميزة للطلاب فقط.',
      'not_teacher': 'هذه الصفحة للمعلم فقط.',
      'attempt_not_found': 'لم يتم العثور على الامتحان.',
      'attempt_finished': 'هذا الامتحان انتهى.',
      'question_not_in_attempt': 'هذا السؤال ليس من هذا الامتحان.',
      'already_answered': 'أجبت عن هذا السؤال من قبل.',
      'empty_answer': 'اكتب إجابتك أولا.',
      'bad_answer': 'الإجابة غير صالحة.',
      'bad_subject': 'المادة غير معروفة.',
      'no_questions': 'لا توجد أسئلة متاحة الآن.',
      'mistake_not_found': 'هذا الخطأ لم يعد في دفترك.',
      'challenge_not_found': 'التحدي غير موجود.',
      'challenge_already_claimed': 'أخذت مكافأة هذا التحدي من قبل.',
      'challenge_not_complete': 'التحدي لم يكتمل بعد.',
    };
    for (final entry in map.entries) {
      if (m.contains(entry.key)) return entry.value;
    }
    return 'حدث خطأ في الخادم. حاول مرة أخرى.';
  }
  if (e is TimeoutException) return 'الاتصال بطيء. حاول مرة أخرى.';
  final s = e.toString().toLowerCase();
  if (s.contains('socket') ||
      s.contains('clientexception') ||
      s.contains('failed host lookup') ||
      s.contains('connection') ||
      s.contains('xmlhttprequest')) {
    return 'لا يوجد اتصال بالإنترنت. تأكد من الشبكة وحاول مرة أخرى.';
  }
  return 'حدث خطأ غير متوقع. حاول مرة أخرى.';
}
