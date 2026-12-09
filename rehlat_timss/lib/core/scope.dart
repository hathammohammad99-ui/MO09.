import 'package:flutter/widgets.dart';

import 'state.dart';

/// يوفر حالة التطبيق لكل الشاشات.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  /// يعيد بناء الشاشة عند أي تغير في الحالة.
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// يقرأ الحالة بدون الاشتراك في تغيراتها.
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
