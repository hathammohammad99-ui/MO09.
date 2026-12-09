import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rehlat_timss/core/api.dart';
import 'package:rehlat_timss/core/models.dart';
import 'package:rehlat_timss/core/state.dart';
import 'package:rehlat_timss/core/theme.dart';
import 'package:rehlat_timss/features/exam/result_screen.dart';
import 'package:rehlat_timss/main.dart';

/// نسخة وهمية من الخادم لاختبار الواجهة بدون إنترنت.
class FakeApi implements Api {
  FakeApi({this.role = 'student'});

  String? role;
  bool signedIn = false;
  final calls = <String>[];
  final _auth = StreamController<void>.broadcast();

  @override
  Stream<void> get authChanges => _auth.stream;

  @override
  bool get hasSession => signedIn;

  @override
  Future<void> signIn(String email, String password) async {
    signedIn = true;
    _auth.add(null);
  }

  @override
  Future<void> signOut() async {
    signedIn = false;
    _auth.add(null);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
    required String fullName,
    required int grade,
    required String school,
  }) async {}

  @override
  Future<void> confirmSignup(String email, String code) async {}

  @override
  Future<void> resendSignup(String email) async {}

  @override
  Future<void> sendRecovery(String email) async {}

  @override
  Future<void> resetPassword(
    String email,
    String code,
    String newPassword,
  ) async {}

  @override
  Future<Map<String, dynamic>> ai(
    String function,
    Map<String, dynamic> body,
  ) async {
    calls.add('ai:${body['action']}');
    if (body['action'] == 'coach')
      return {
        'why': 'خلطت بين الجمع والضرب.',
        'idea': 'اضرب أولا.',
        'tip': 'راجع الترتيب.',
      };
    return {
      'points': 1.5,
      'max_points': 2,
      'is_correct': false,
      'xp': 15,
      'feedback': {
        'summary': 'إجابة جيدة.',
        'good': ['ذكرت الفكرة'],
        'improve': ['اشرح أكثر'],
        'model_answer': 'النموذج',
      },
    };
  }

  static Map<String, dynamic> question(
    String id,
    String type, {
    String prompt = 'ما ناتج 2 + 3؟',
  }) => {
    'id': id,
    'subject': 'math',
    'domain': 'g4_numbers',
    'domain_name': 'الأعداد والعمليات',
    'cognitive': 'knowing',
    'type': type,
    'prompt': prompt,
    'choices': type == 'mcq' ? ['4', '5', '6', '7'] : [],
    'unit': null,
    'model3d': null,
    'points': type == 'essay' ? 2 : 1,
  };

  @override
  Future<dynamic> rpc(String fn, [Map<String, dynamic>? params]) async {
    calls.add(fn);
    switch (fn) {
      case 'my_role':
        return {
          'role': role,
          'full_name': role == 'teacher' ? 'م. محمد' : 'سعد أحمد خالد',
          'grade': 4,
        };
      case 'my_dashboard':
        return {
          'profile': {
            'id': 'u1',
            'full_name': 'سعد أحمد خالد',
            'grade': 4,
            'school': 'مدرسة النور',
            'xp': 120,
            'level': 2,
          },
          'exams_done': 1,
          'games_won': 0,
          'domains': [
            {
              'key': 'g4_numbers',
              'name': 'الأعداد والعمليات',
              'subject': 'math',
              'answered': 5,
              'accuracy': 80,
              'avg_time_ms': 12000,
            },
          ],
          'repeated_errors': [],
          'challenges': [],
          'open_mistakes': 0,
          'recent_attempts': [],
        };
      case 'start_exam':
        return {
          'attempt_id': 'a1',
          'subject': 'mixed',
          'questions': [
            question('q1', 'mcq'),
            question('q2', 'essay', prompt: 'اشرح كيف جمعت العددين.'),
          ],
        };
      case 'submit_answer':
        final essay = params!['p_question'] == 'q2';
        if (essay) return {'pending': true, 'answer_id': 2};
        return {
          'pending': false,
          'answer_id': 1,
          'is_correct': params['p_answer'] == '1',
          'xp': params['p_answer'] == '1' ? 10 : 0,
          'correct_answer': '1',
          'correct_answer_text': '5',
          'explanation': 'مجموع 2 و3 هو 5.',
        };
      case 'finish_attempt':
      case 'attempt_summary':
        return {
          'attempt_id': 'a1',
          'subject': 'mixed',
          'score': 2.5,
          'max_score': 3,
          'won': null,
          'bonus_xp': 20,
          'xp_earned': 45,
          'total_xp': 165,
          'items': [
            {
              'order': 1,
              'question_id': 'q1',
              'answer_id': 1,
              'domain_name': 'الأعداد والعمليات',
              'type': 'mcq',
              'prompt': 'ما ناتج 2 + 3؟',
              'answered': true,
              'is_correct': true,
              'points': 1,
              'max_points': 1,
              'time_ms': 8000,
            },
            {
              'order': 2,
              'question_id': 'q2',
              'answer_id': 2,
              'domain_name': 'الأعداد والعمليات',
              'type': 'essay',
              'prompt': 'اشرح.',
              'answered': true,
              'is_correct': false,
              'points': 1.5,
              'max_points': 2,
              'time_ms': 70000,
            },
          ],
        };
      case 'teacher_overview':
        return {
          'students': [
            {
              'id': 'u1',
              'full_name': 'سعد أحمد خالد',
              'grade': 4,
              'school': 'مدرسة النور',
              'xp': 120,
              'level': 2,
              'exams_done': 1,
              'avg_percent': 83,
              'last_active': null,
              'weakest_domain': {
                'key': 'g4_data',
                'name': 'البيانات',
                'accuracy': 40,
              },
              'repeated_errors': [],
            },
          ],
          'common_mistakes': [],
          'domains': [
            {
              'key': 'g4_data',
              'name': 'البيانات',
              'subject': 'math',
              'answered': 6,
              'accuracy': 40,
              'avg_time_ms': 50000,
              'grade': 4,
            },
          ],
        };
    }
    throw StateError('rpc غير متوقعة: $fn');
  }
}

Future<AppState> boot(WidgetTester tester, FakeApi api) async {
  tester.view.physicalSize = const Size(900, 1800);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  final state = AppState(api);
  await tester.pumpWidget(RehlatApp(state: state));
  await state.refresh();
  await tester.pumpAndSettle();
  return state;
}

void main() {
  group('الخبرة والمستوى', () {
    test('المستوى يتبع جذر الخبرة', () {
      expect(levelForXp(0), 1);
      expect(levelForXp(49), 1);
      expect(levelForXp(50), 2);
      expect(levelForXp(200), 3);
      expect(xpForLevel(3), 200);
    });

    test('ألوان الخريطة الزمنية', () {
      expect(timeColor(5000), AppColors.green);
      expect(timeColor(100000), AppColors.red);
    });
  });

  testWidgets('بدون تسجيل دخول تظهر شاشة الترحيب', (tester) async {
    await boot(tester, FakeApi());
    expect(find.text('حساب جديد'), findsOneWidget);
    expect(find.text('دخول المعلم'), findsOneWidget);
  });

  testWidgets('الطالب المسجل يرى لوحته', (tester) async {
    final api = FakeApi()..signedIn = true;
    await boot(tester, api);
    expect(find.textContaining('سعد'), findsWidgets);
    expect(find.textContaining('ابدأ امتحان'), findsOneWidget);
  });

  testWidgets('المعلم يرى لوحة المعلم', (tester) async {
    final api = FakeApi(role: 'teacher')..signedIn = true;
    await boot(tester, api);
    expect(find.textContaining('لوحة المعلم'), findsOneWidget);
    expect(find.text('سعد أحمد خالد'), findsOneWidget);
  });

  testWidgets('امتحان كامل: إجابة، تصحيح مقالي، نتيجة', (tester) async {
    final api = FakeApi()..signedIn = true;
    await boot(tester, api);
    await tester.tap(find.textContaining('ابدأ امتحان'));
    await tester.pumpAndSettle();
    expect(find.text('ما ناتج 2 + 3؟'), findsOneWidget);

    await tester.tap(find.text('5'));
    await tester.pump();
    await tester.tap(find.text('تأكيد الإجابة'));
    await tester.pumpAndSettle();
    expect(find.textContaining('أحسنت'), findsOneWidget);

    await tester.tap(find.text('السؤال التالي'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'جمعت اثنين مع ثلاثة فصار الناتج خمسة',
    );
    await tester.pump();
    await tester.tap(find.text('تأكيد الإجابة'));
    await tester.pumpAndSettle();
    expect(api.calls, contains('ai:grade'));
    expect(find.text('إجابة جيدة.'), findsOneWidget);

    await tester.tap(find.text('إنهاء الامتحان'));
    await tester.pumpAndSettle();
    expect(find.text('خريطة الوقت'), findsOneWidget);
    expect(find.textContaining('2.5 من 3'), findsOneWidget);
  });
}
