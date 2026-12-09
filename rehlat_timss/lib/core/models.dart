// نماذج البيانات القادمة من قاعدة البيانات.

const Map<String, String> subjectNames = {
  'math': 'الرياضيات',
  'science': 'العلوم',
  'mixed': 'رياضيات وعلوم',
  'game': 'الهروب من الكوكب',
};

/// المستوى = جذر (الخبرة ÷ 50) مقربا للأسفل + 1، مطابق لدالة قاعدة البيانات.
int levelForXp(int xp) => _sqrtInt(xp <= 0 ? 0 : xp / 50) + 1;

int _sqrtInt(double v) {
  var r = 0;
  while ((r + 1) * (r + 1) <= v) {
    r++;
  }
  return r;
}

/// أول نقطة خبرة تلزم للوصول إلى مستوى معين.
int xpForLevel(int level) => 50 * (level - 1) * (level - 1);

class Question {
  Question({
    required this.id,
    required this.subject,
    required this.domain,
    required this.domainName,
    required this.cognitive,
    required this.type,
    required this.prompt,
    required this.choices,
    required this.unit,
    required this.model3d,
    required this.points,
  });

  final String id;
  final String subject;
  final String domain;
  final String domainName;
  final String cognitive;
  final String type; // mcq | numeric | essay
  final String prompt;
  final List<String> choices;
  final String? unit;
  final String? model3d;
  final int points;

  bool get isEssay => type == 'essay';

  factory Question.fromJson(Map<String, dynamic> j) => Question(
    id: j['id'] as String,
    subject: j['subject'] as String,
    domain: j['domain'] as String,
    domainName: (j['domain_name'] ?? '') as String,
    cognitive: j['cognitive'] as String,
    type: j['type'] as String,
    prompt: j['prompt'] as String,
    choices: ((j['choices'] as List?) ?? const [])
        .map((e) => e as String)
        .toList(),
    unit: j['unit'] as String?,
    model3d: j['model3d'] as String?,
    points: (j['points'] as num).toInt(),
  );
}

class ExamSession {
  ExamSession({
    required this.attemptId,
    required this.subject,
    required this.questions,
  });

  final String attemptId;
  final String subject;
  final List<Question> questions;

  factory ExamSession.fromJson(Map<String, dynamic> j) => ExamSession(
    attemptId: j['attempt_id'] as String,
    subject: j['subject'] as String,
    questions: (j['questions'] as List)
        .map((e) => Question.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class SubmitResult {
  SubmitResult({
    required this.pending,
    required this.answerId,
    required this.isCorrect,
    required this.xp,
    required this.correctAnswer,
    required this.correctAnswerText,
    required this.explanation,
  });

  final bool pending;
  final int answerId;
  final bool isCorrect;
  final int xp;

  /// في أسئلة الاختيار: رقم الخيار الصحيح.
  final String? correctAnswer;
  final String? correctAnswerText;
  final String? explanation;

  int? get correctIndex => int.tryParse(correctAnswer ?? '');

  factory SubmitResult.fromJson(Map<String, dynamic> j) => SubmitResult(
    pending: j['pending'] as bool? ?? false,
    answerId: (j['answer_id'] as num).toInt(),
    isCorrect: j['is_correct'] as bool? ?? false,
    xp: (j['xp'] as num?)?.toInt() ?? 0,
    correctAnswer: j['correct_answer'] as String?,
    correctAnswerText: j['correct_answer_text'] as String?,
    explanation: j['explanation'] as String?,
  );
}

/// نتيجة تصحيح السؤال المقالي بالذكاء الاصطناعي.
class EssayGrade {
  EssayGrade({
    required this.points,
    required this.maxPoints,
    required this.xp,
    required this.summary,
    required this.good,
    required this.improve,
    required this.modelAnswer,
  });

  final double points;
  final double maxPoints;
  final int xp;
  final String summary;
  final List<String> good;
  final List<String> improve;
  final String modelAnswer;

  bool get isFull => points >= maxPoints;

  factory EssayGrade.fromJson(Map<String, dynamic> j) {
    final fb = (j['feedback'] as Map?)?.cast<String, dynamic>() ?? const {};
    List<String> list(Object? v) =>
        ((v as List?) ?? const []).map((e) => e.toString()).toList();
    return EssayGrade(
      points: (j['points'] as num).toDouble(),
      maxPoints: (j['max_points'] as num?)?.toDouble() ?? 2,
      xp: (j['xp'] as num?)?.toInt() ?? 0,
      summary: (fb['summary'] ?? '') as String,
      good: list(fb['good']),
      improve: list(fb['improve']),
      modelAnswer: (fb['model_answer'] ?? '') as String,
    );
  }
}

/// شرح "لماذا أخطأت؟" من المدرب الذكي.
class CoachNote {
  CoachNote({required this.why, required this.idea, required this.tip});

  final String why;
  final String idea;
  final String tip;

  factory CoachNote.fromJson(Map<String, dynamic> j) => CoachNote(
    why: (j['why'] ?? '') as String,
    idea: (j['idea'] ?? '') as String,
    tip: (j['tip'] ?? '') as String,
  );
}

class DomainStat {
  DomainStat({
    required this.key,
    required this.name,
    required this.subject,
    required this.answered,
    required this.accuracy,
    required this.avgTimeMs,
  });

  final String key;
  final String name;
  final String subject;
  final int answered;
  final int? accuracy;
  final int avgTimeMs;

  factory DomainStat.fromJson(Map<String, dynamic> j) => DomainStat(
    key: j['key'] as String,
    name: j['name'] as String,
    subject: (j['subject'] ?? '') as String,
    answered: (j['answered'] as num?)?.toInt() ?? 0,
    accuracy: (j['accuracy'] as num?)?.toInt(),
    avgTimeMs: (j['avg_time_ms'] as num?)?.toInt() ?? 0,
  );
}

class RepeatedError {
  RepeatedError({
    required this.domain,
    required this.name,
    required this.wrong,
    required this.total,
    required this.accuracy,
    required this.tip,
  });

  final String domain;
  final String name;
  final int wrong;
  final int total;
  final int accuracy;
  final String tip;

  factory RepeatedError.fromJson(Map<String, dynamic> j) => RepeatedError(
    domain: j['domain'] as String,
    name: j['name'] as String,
    wrong: (j['wrong'] as num).toInt(),
    total: (j['total'] as num).toInt(),
    accuracy: (j['accuracy'] as num).toInt(),
    tip: (j['tip'] ?? '') as String,
  );
}

class Challenge {
  Challenge({
    required this.key,
    required this.title,
    required this.period,
    required this.target,
    required this.progress,
    required this.reward,
    required this.claimed,
  });

  final String key;
  final String title;
  final String period; // daily | weekly | once
  final int target;
  final int progress;
  final int reward;
  final bool claimed;

  bool get complete => progress >= target;

  factory Challenge.fromJson(Map<String, dynamic> j) => Challenge(
    key: j['key'] as String,
    title: j['title'] as String,
    period: j['period'] as String,
    target: (j['target'] as num).toInt(),
    progress: (j['progress'] as num).toInt(),
    reward: (j['reward'] as num).toInt(),
    claimed: j['claimed'] as bool? ?? false,
  );
}

class AttemptBrief {
  AttemptBrief({
    required this.id,
    required this.subject,
    required this.score,
    required this.maxScore,
    required this.finishedAt,
    required this.won,
  });

  final String id;
  final String subject;
  final double? score;
  final double? maxScore;
  final DateTime? finishedAt;
  final bool? won;

  double? get percent => (score == null || maxScore == null || maxScore == 0)
      ? null
      : 100 * score! / maxScore!;

  factory AttemptBrief.fromJson(Map<String, dynamic> j) => AttemptBrief(
    id: j['id'] as String,
    subject: j['subject'] as String,
    score: (j['score'] as num?)?.toDouble(),
    maxScore: (j['max_score'] as num?)?.toDouble(),
    finishedAt: j['finished_at'] == null
        ? null
        : DateTime.parse(j['finished_at'] as String).toLocal(),
    won: j['won'] as bool?,
  );
}

class Dashboard {
  Dashboard({
    required this.id,
    required this.fullName,
    required this.grade,
    required this.school,
    required this.xp,
    required this.level,
    required this.examsDone,
    required this.gamesWon,
    required this.domains,
    required this.repeated,
    required this.challenges,
    required this.openMistakes,
    required this.recent,
  });

  final String id;
  final String fullName;
  final int grade;
  final String school;
  final int xp;
  final int level;
  final int examsDone;
  final int gamesWon;
  final List<DomainStat> domains;
  final List<RepeatedError> repeated;
  final List<Challenge> challenges;
  final int openMistakes;
  final List<AttemptBrief> recent;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  int get claimable => challenges.where((c) => c.complete && !c.claimed).length;

  factory Dashboard.fromJson(Map<String, dynamic> j) {
    final p = j['profile'] as Map<String, dynamic>;
    List<T> list<T>(String k, T Function(Map<String, dynamic>) f) =>
        ((j[k] as List?) ?? const [])
            .map((e) => f(e as Map<String, dynamic>))
            .toList();
    return Dashboard(
      id: p['id'] as String,
      fullName: p['full_name'] as String,
      grade: (p['grade'] as num).toInt(),
      school: (p['school'] ?? '') as String,
      xp: (p['xp'] as num).toInt(),
      level: (p['level'] as num).toInt(),
      examsDone: (j['exams_done'] as num?)?.toInt() ?? 0,
      gamesWon: (j['games_won'] as num?)?.toInt() ?? 0,
      domains: list('domains', DomainStat.fromJson),
      repeated: list('repeated_errors', RepeatedError.fromJson),
      challenges: list('challenges', Challenge.fromJson),
      openMistakes: (j['open_mistakes'] as num?)?.toInt() ?? 0,
      recent: list('recent_attempts', AttemptBrief.fromJson),
    );
  }
}

class ResultItem {
  ResultItem({
    required this.order,
    required this.questionId,
    required this.answerId,
    required this.domainName,
    required this.type,
    required this.prompt,
    required this.answered,
    required this.isCorrect,
    required this.points,
    required this.maxPoints,
    required this.timeMs,
  });

  final int order;
  final String questionId;
  final int? answerId;
  final String domainName;
  final String type;
  final String prompt;
  final bool answered;
  final bool? isCorrect;
  final double? points;
  final double maxPoints;
  final int timeMs;

  /// سؤال مقالي أجيب عليه ولم يصحح بعد (فشل المصحح الذكي مؤقتا).
  bool get pendingEssay => type == 'essay' && answered && points == null;

  factory ResultItem.fromJson(Map<String, dynamic> j) => ResultItem(
    order: (j['order'] as num).toInt(),
    questionId: j['question_id'] as String,
    answerId: (j['answer_id'] as num?)?.toInt(),
    domainName: j['domain_name'] as String,
    type: j['type'] as String,
    prompt: j['prompt'] as String,
    answered: j['answered'] as bool? ?? false,
    isCorrect: j['is_correct'] as bool?,
    points: (j['points'] as num?)?.toDouble(),
    maxPoints: (j['max_points'] as num).toDouble(),
    timeMs: (j['time_ms'] as num?)?.toInt() ?? 0,
  );
}

class AttemptSummary {
  AttemptSummary({
    required this.attemptId,
    required this.subject,
    required this.score,
    required this.maxScore,
    required this.won,
    required this.bonusXp,
    required this.xpEarned,
    required this.totalXp,
    required this.items,
  });

  final String attemptId;
  final String subject;
  final double score;
  final double maxScore;
  final bool? won;
  final int bonusXp;
  final int xpEarned;
  final int totalXp;
  final List<ResultItem> items;

  double get percent => maxScore == 0 ? 0 : 100 * score / maxScore;

  factory AttemptSummary.fromJson(Map<String, dynamic> j) => AttemptSummary(
    attemptId: j['attempt_id'] as String,
    subject: j['subject'] as String,
    score: (j['score'] as num?)?.toDouble() ?? 0,
    maxScore: (j['max_score'] as num?)?.toDouble() ?? 0,
    won: j['won'] as bool?,
    bonusXp: (j['bonus_xp'] as num?)?.toInt() ?? 0,
    xpEarned: (j['xp_earned'] as num?)?.toInt() ?? 0,
    totalXp: (j['total_xp'] as num?)?.toInt() ?? 0,
    items: ((j['items'] as List?) ?? const [])
        .map((e) => ResultItem.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class Mistake {
  Mistake({
    required this.answerId,
    required this.question,
    required this.givenText,
    required this.correctText,
    required this.explanation,
    required this.points,
    required this.timesWrong,
    required this.coach,
    required this.essaySummary,
  });

  final int answerId;
  final Question question;
  final String givenText;
  final String correctText;
  final String explanation;
  final double? points;
  final int timesWrong;
  final CoachNote? coach;
  final String essaySummary;

  factory Mistake.fromJson(Map<String, dynamic> j) {
    final fb = (j['ai_feedback'] as Map?)?.cast<String, dynamic>() ?? const {};
    final coach = fb['coach'] as Map?;
    final grade = fb['grade'] as Map?;
    return Mistake(
      answerId: (j['answer_id'] as num).toInt(),
      question: Question.fromJson(j['question'] as Map<String, dynamic>),
      givenText: (j['given_text'] ?? j['given'] ?? '') as String,
      correctText: (j['correct_answer_text'] ?? '') as String,
      explanation: (j['explanation'] ?? '') as String,
      points: (j['points'] as num?)?.toDouble(),
      timesWrong: (j['times_wrong'] as num?)?.toInt() ?? 1,
      coach: coach == null
          ? null
          : CoachNote.fromJson(coach.cast<String, dynamic>()),
      essaySummary: (grade?['summary'] ?? '') as String,
    );
  }
}

class RetryResult {
  RetryResult({
    required this.isCorrect,
    required this.xp,
    required this.correctText,
    required this.explanation,
  });

  final bool isCorrect;
  final int xp;
  final String? correctText;
  final String? explanation;

  factory RetryResult.fromJson(Map<String, dynamic> j) => RetryResult(
    isCorrect: j['is_correct'] as bool,
    xp: (j['xp'] as num?)?.toInt() ?? 0,
    correctText: j['correct_answer_text'] as String?,
    explanation: j['explanation'] as String?,
  );
}

class StudentRow {
  StudentRow({
    required this.id,
    required this.fullName,
    required this.grade,
    required this.school,
    required this.xp,
    required this.level,
    required this.examsDone,
    required this.avgPercent,
    required this.lastActive,
    required this.weakest,
    required this.repeated,
  });

  final String id;
  final String fullName;
  final int grade;
  final String school;
  final int xp;
  final int level;
  final int examsDone;
  final int? avgPercent;
  final DateTime? lastActive;
  final ({String name, int accuracy})? weakest;
  final List<RepeatedError> repeated;

  factory StudentRow.fromJson(Map<String, dynamic> j) {
    final w = j['weakest_domain'] as Map?;
    return StudentRow(
      id: j['id'] as String,
      fullName: j['full_name'] as String,
      grade: (j['grade'] as num).toInt(),
      school: (j['school'] ?? '') as String,
      xp: (j['xp'] as num).toInt(),
      level: (j['level'] as num).toInt(),
      examsDone: (j['exams_done'] as num?)?.toInt() ?? 0,
      avgPercent: (j['avg_percent'] as num?)?.toInt(),
      lastActive: j['last_active'] == null
          ? null
          : DateTime.parse(j['last_active'] as String).toLocal(),
      weakest: w == null
          ? null
          : (
              name: w['name'] as String,
              accuracy: (w['accuracy'] as num).toInt(),
            ),
      repeated: ((j['repeated_errors'] as List?) ?? const [])
          .map((e) => RepeatedError.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CommonMistake {
  CommonMistake({
    required this.questionId,
    required this.grade,
    required this.subject,
    required this.domainName,
    required this.prompt,
    required this.type,
    required this.wrong,
    required this.total,
    required this.correctText,
    required this.topWrong,
  });

  final String questionId;
  final int grade;
  final String subject;
  final String domainName;
  final String prompt;
  final String type;
  final int wrong;
  final int total;
  final String correctText;
  final String? topWrong;

  factory CommonMistake.fromJson(Map<String, dynamic> j) => CommonMistake(
    questionId: j['question_id'] as String,
    grade: (j['grade'] as num).toInt(),
    subject: j['subject'] as String,
    domainName: j['domain_name'] as String,
    prompt: j['prompt'] as String,
    type: j['type'] as String,
    wrong: (j['wrong'] as num).toInt(),
    total: (j['total'] as num).toInt(),
    correctText: (j['correct_answer_text'] ?? '') as String,
    topWrong: j['top_wrong_answer'] as String?,
  );
}

class TeacherOverview {
  TeacherOverview({
    required this.students,
    required this.common,
    required this.domains,
  });

  final List<StudentRow> students;
  final List<CommonMistake> common;
  final List<({int grade, DomainStat stat})> domains;

  factory TeacherOverview.fromJson(Map<String, dynamic> j) => TeacherOverview(
    students: ((j['students'] as List?) ?? const [])
        .map((e) => StudentRow.fromJson(e as Map<String, dynamic>))
        .toList(),
    common: ((j['common_mistakes'] as List?) ?? const [])
        .map((e) => CommonMistake.fromJson(e as Map<String, dynamic>))
        .toList(),
    domains: ((j['domains'] as List?) ?? const [])
        .map(
          (e) => (
            grade: ((e as Map)['grade'] as num).toInt(),
            stat: DomainStat.fromJson(e.cast<String, dynamic>()),
          ),
        )
        .toList(),
  );
}

class StudentMistakeRow {
  StudentMistakeRow({
    required this.prompt,
    required this.domainName,
    required this.given,
    required this.correct,
    required this.corrected,
  });

  final String prompt;
  final String domainName;
  final String given;
  final String correct;
  final bool corrected;
}

class StudentDetail {
  StudentDetail({
    required this.profile,
    required this.domains,
    required this.repeated,
    required this.attempts,
    required this.mistakes,
  });

  final StudentRow profile;
  final List<DomainStat> domains;
  final List<RepeatedError> repeated;
  final List<AttemptBrief> attempts;
  final List<StudentMistakeRow> mistakes;

  factory StudentDetail.fromJson(Map<String, dynamic> j) {
    final p = j['profile'] as Map<String, dynamic>;
    return StudentDetail(
      profile: StudentRow.fromJson({...p, 'exams_done': 0}),
      domains: ((j['domains'] as List?) ?? const [])
          .map((e) => DomainStat.fromJson(e as Map<String, dynamic>))
          .toList(),
      repeated: ((j['repeated_errors'] as List?) ?? const [])
          .map((e) => RepeatedError.fromJson(e as Map<String, dynamic>))
          .toList(),
      attempts: ((j['attempts'] as List?) ?? const [])
          .map((e) => AttemptBrief.fromJson(e as Map<String, dynamic>))
          .toList(),
      mistakes: ((j['mistakes'] as List?) ?? const [])
          .map(
            (e) => StudentMistakeRow(
              prompt: (e as Map)['prompt'] as String,
              domainName: e['domain_name'] as String,
              given: (e['given_text'] ?? '') as String,
              correct: (e['correct_answer_text'] ?? '') as String,
              corrected: e['corrected'] as bool? ?? false,
            ),
          )
          .toList(),
    );
  }
}
