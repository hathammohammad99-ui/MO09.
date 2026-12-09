import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'core/api.dart';
import 'core/scope.dart';
import 'core/state.dart';
import 'core/theme.dart';
import 'features/auth/auth_screens.dart';
import 'features/student/student_home.dart';
import 'features/teacher/teacher_home.dart';
import 'widgets/common.dart';
import 'widgets/mascot.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(url: supabaseUrl, anonKey: supabaseKey);
  final state = AppState(SupabaseApi(Supabase.instance.client));
  runApp(RehlatApp(state: state));
  state.refresh();
}

/// جذر التطبيق: واجهة عربية من اليمين لليسار وحالة مشتركة.
class RehlatApp extends StatelessWidget {
  const RehlatApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        home: const Gate(),
      ),
    );
  }
}

/// يختار الشاشة الرئيسية بحسب حالة تسجيل الدخول.
class Gate extends StatelessWidget {
  const Gate({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    switch (app.status) {
      case SessionStatus.loading:
        return const Scaffold(
          body: SpaceBackground(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Mascot(size: 100, mood: MascotMood.happy),
                  SizedBox(height: 16),
                  CircularProgressIndicator(color: Colors.white),
                ],
              ),
            ),
          ),
        );
      case SessionStatus.signedOut:
        return const WelcomeScreen();
      case SessionStatus.student:
        return const StudentHome();
      case SessionStatus.teacher:
        return const TeacherHome();
      case SessionStatus.error:
        return Scaffold(
          body: PageShell(
            child: ErrorView(message: app.errorMessage, onRetry: app.refresh),
          ),
        );
    }
  }
}
