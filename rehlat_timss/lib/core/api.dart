import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'errors.dart';

/// واجهة الاتصال بالخادم. التطبيق يتعامل معها فقط، فيسهل استبدالها بنسخة تجريبية في الاختبارات.
abstract class Api {
  /// يصدر حدثا كلما تغيرت حالة تسجيل الدخول.
  Stream<void> get authChanges;

  bool get hasSession;

  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required int grade,
    required String school,
  });

  Future<void> confirmSignup(String email, String code);

  Future<void> resendSignup(String email);

  Future<void> signIn(String email, String password);

  Future<void> signOut();

  /// يرسل كود استعادة كلمة السر إلى الإيميل.
  Future<void> sendRecovery(String email);

  /// يتحقق من كود الاستعادة ثم يعين كلمة سر جديدة ويسجل الخروج.
  Future<void> resetPassword(String email, String code, String newPassword);

  /// يستدعي دالة في قاعدة البيانات ويرجع النتيجة (Map أو List).
  Future<dynamic> rpc(String fn, [Map<String, dynamic>? params]);

  /// يستدعي دالة الخادم الخاصة بالذكاء الاصطناعي (مفتاح Gemini محفوظ هناك فقط).
  Future<Map<String, dynamic>> ai(String function, Map<String, dynamic> body);
}

class SupabaseApi implements Api {
  SupabaseApi(this._client);

  final SupabaseClient _client;

  @override
  Stream<void> get authChanges => _client.auth.onAuthStateChange.map((_) {});

  @override
  bool get hasSession => _client.auth.currentSession != null;

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required int grade,
    required String school,
  }) async {
    final res = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'full_name': fullName, 'grade': grade, 'school': school},
    );
    // عند وجود حساب مؤكد بنفس الإيميل يرجع Supabase مستخدما بلا هويات بدل خطأ، حماية للخصوصية.
    final identities = res.user?.identities;
    if (res.user != null && identities != null && identities.isEmpty) {
      throw AppException('هذا الإيميل مسجل من قبل. جرب تسجيل الدخول.');
    }
  }

  @override
  Future<void> confirmSignup(String email, String code) async {
    await _client.auth.verifyOTP(
      email: email,
      token: code,
      type: OtpType.signup,
    );
  }

  @override
  Future<void> resendSignup(String email) async {
    await _client.auth.resend(type: OtpType.signup, email: email);
  }

  @override
  Future<void> signIn(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  @override
  Future<void> signOut() => _client.auth.signOut();

  @override
  Future<void> sendRecovery(String email) =>
      _client.auth.resetPasswordForEmail(email);

  @override
  Future<void> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {
    await _client.auth.verifyOTP(
      email: email,
      token: code,
      type: OtpType.recovery,
    );
    await _client.auth.updateUser(UserAttributes(password: newPassword));
    await _client.auth.signOut();
  }

  @override
  Future<dynamic> rpc(String fn, [Map<String, dynamic>? params]) {
    return _client.rpc(fn, params: params).timeout(const Duration(seconds: 25));
  }

  @override
  Future<Map<String, dynamic>> ai(
    String function,
    Map<String, dynamic> body,
  ) async {
    try {
      final res = await _client.functions
          .invoke(function, body: body)
          .timeout(const Duration(seconds: 60));
      final data = res.data;
      if (data is Map<String, dynamic>) return data;
      throw AppException('رد غير متوقع من المصحح الذكي.');
    } on FunctionException catch (e) {
      final d = e.details;
      if (d is Map && d['error'] is String) {
        throw AppException(d['error'] as String);
      }
      throw AppException('تعذر الاتصال بالمصحح الذكي. حاول مرة أخرى بعد قليل.');
    }
  }
}
