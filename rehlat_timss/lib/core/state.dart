import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api.dart';
import 'errors.dart';
import 'models.dart';
import 'repo.dart';

enum SessionStatus { loading, signedOut, student, teacher, error }

/// حالة التطبيق العامة: من هو المستخدم الحالي ولوحته.
class AppState extends ChangeNotifier {
  AppState(Api api) : _api = api, repo = Repo(api) {
    _sub = api.authChanges.listen((_) => refresh());
  }

  final Api _api;
  final Repo repo;
  StreamSubscription<void>? _sub;

  SessionStatus status = SessionStatus.loading;
  String? teacherName;
  String errorMessage = '';
  Dashboard? dashboard;
  bool _refreshing = false;
  bool _again = false;
  bool _paused = false;

  /// يحدد دور المستخدم بعد أي تغير في تسجيل الدخول.
  Future<void> refresh() async {
    if (_paused) return;
    if (_refreshing) {
      _again = true;
      return;
    }
    _refreshing = true;
    try {
      do {
        _again = false;
        await _resolve();
      } while (_again);
    } finally {
      _refreshing = false;
    }
  }

  Future<void> _resolve() async {
    if (!_api.hasSession) {
      dashboard = null;
      teacherName = null;
      _set(SessionStatus.signedOut);
      return;
    }
    try {
      final r = await repo.myRole();
      if (r.role == 'teacher') {
        teacherName = r.fullName;
        _set(SessionStatus.teacher);
      } else if (r.role == 'student') {
        await loadDashboard(notify: false);
        _set(SessionStatus.student);
      } else {
        await _api.signOut();
        _set(SessionStatus.signedOut);
      }
    } catch (e) {
      errorMessage = arabicError(e);
      _set(SessionStatus.error);
    }
  }

  Future<void> loadDashboard({bool notify = true}) async {
    dashboard = await repo.dashboard();
    if (notify) notifyListeners();
  }

  /// يحدث اللوحة بصمت بعد الامتحانات والتحديات.
  Future<void> reloadQuietly() async {
    try {
      await loadDashboard();
    } catch (_) {
      // تبقى اللوحة القديمة معروضة، وأي فشل يظهر عند التحميل التالي.
    }
  }

  /// تسجيل دخول مع التحقق من الدور: شاشة الطالب لا تدخل المعلم والعكس.
  Future<void> login(
    String email,
    String password, {
    required bool teacher,
  }) async {
    _paused = true;
    try {
      await _api.signIn(email, password);
      final r = await repo.myRole();
      final ok = teacher ? r.role == 'teacher' : r.role == 'student';
      if (!ok) {
        await _api.signOut();
        throw AppException(
          teacher
              ? 'هذا الحساب ليس حساب معلم.'
              : 'هذا حساب معلم. استعمل زر دخول المعلم.',
        );
      }
    } finally {
      _paused = false;
    }
    await refresh();
  }

  Future<void> signOut() async {
    await _api.signOut();
    await refresh();
  }

  void _set(SessionStatus s) {
    status = s;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
