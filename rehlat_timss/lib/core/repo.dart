import 'api.dart';
import 'models.dart';

/// طبقة تحول نتائج قاعدة البيانات إلى كائنات مفهومة.
class Repo {
  Repo(this.api);

  final Api api;

  Map<String, dynamic> _map(dynamic v) => (v as Map).cast<String, dynamic>();

  Future<({String? role, String? fullName, int? grade})> myRole() async {
    final m = _map(await api.rpc('my_role'));
    return (
      role: m['role'] as String?,
      fullName: m['full_name'] as String?,
      grade: (m['grade'] as num?)?.toInt(),
    );
  }

  Future<Dashboard> dashboard() async =>
      Dashboard.fromJson(_map(await api.rpc('my_dashboard')));

  Future<ExamSession> startExam(String subject) async => ExamSession.fromJson(
    _map(await api.rpc('start_exam', {'p_subject': subject})),
  );

  Future<SubmitResult> submitAnswer({
    required String attemptId,
    required String questionId,
    required String answer,
    required int timeMs,
  }) async {
    final r = await api.rpc('submit_answer', {
      'p_attempt': attemptId,
      'p_question': questionId,
      'p_answer': answer,
      'p_time_ms': timeMs,
    });
    return SubmitResult.fromJson(_map(r));
  }

  Future<AttemptSummary> finishAttempt(String attemptId) async =>
      AttemptSummary.fromJson(
        _map(await api.rpc('finish_attempt', {'p_attempt': attemptId})),
      );

  Future<AttemptSummary> attemptSummary(String attemptId) async =>
      AttemptSummary.fromJson(
        _map(await api.rpc('attempt_summary', {'p_attempt': attemptId})),
      );

  Future<EssayGrade> gradeEssay(int answerId) async => EssayGrade.fromJson(
    await api.ai('ai', {'action': 'grade', 'answer_id': answerId}),
  );

  Future<CoachNote> coach(int answerId) async => CoachNote.fromJson(
    await api.ai('ai', {'action': 'coach', 'answer_id': answerId}),
  );

  Future<List<Mistake>> mistakes() async {
    final r = await api.rpc('my_mistakes') as List;
    return r.map((e) => Mistake.fromJson(_map(e))).toList();
  }

  Future<RetryResult> retryMistake(String questionId, String answer) async =>
      RetryResult.fromJson(
        _map(
          await api.rpc('retry_mistake', {
            'p_question': questionId,
            'p_answer': answer,
          }),
        ),
      );

  Future<void> dismissEssayMistake(String questionId) async {
    await api.rpc('dismiss_essay_mistake', {'p_question': questionId});
  }

  Future<void> recordLabVisit(String model) async {
    await api.rpc('record_lab_visit', {'p_model': model});
  }

  Future<int> claimChallenge(String key) async {
    final r = _map(await api.rpc('claim_challenge', {'p_key': key}));
    return (r['xp'] as num).toInt();
  }

  Future<TeacherOverview> teacherOverview() async =>
      TeacherOverview.fromJson(_map(await api.rpc('teacher_overview')));

  Future<StudentDetail> teacherStudent(String id) async =>
      StudentDetail.fromJson(
        _map(await api.rpc('teacher_student', {'p_student': id})),
      );
}
