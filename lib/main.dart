import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

// يجعل الأرقام والمعادلات تظهر من اليسار لليمين داخل النص العربي
String ltr(String s) => '\u2066$s\u2069';

class Question {
  final int grade;
  final String subject, text;
  final List<String> options;
  final int correct; // رقم الإجابة الصحيحة داخل options (يبدأ من 0)
  const Question(this.grade, this.subject, this.text, this.options, this.correct);
}

// أسئلة أصلية كتبها المطور بنمط TIMSS، وليست أسئلة رسمية.
final List<Question> bank = [
  // الصف الرابع - رياضيات
  Question(4, 'رياضيات', 'ما ناتج ${ltr('345 + 278')} ؟', ['613', '623', '633', '523'], 1),
  Question(4, 'رياضيات', 'ما ناتج ${ltr('6 × 7')} ؟', ['48', '36', '42', '49'], 2),
  Question(4, 'رياضيات', 'أي كسر يساوي نصف العدد الصحيح؟', ['1/4', '2/3', '3/5', '2/4'], 3),
  Question(4, 'رياضيات', 'مستطيل طوله 8 سم وعرضه 5 سم. ما محيطه بالسنتيمتر؟', ['13', '26', '40', '30'], 1),
  Question(4, 'رياضيات', 'ما أكبر عدد فيما يلي؟', ['4,069', '4,690', '4,906', '4,096'], 2),
  Question(4, 'رياضيات', 'وُزّعت 12 قلم رصاص بالتساوي على 4 أطفال. كم قلما أخذ كل طفل؟', ['3', '4', '8', '16'], 0),
  Question(4, 'رياضيات', 'كان في الحافلة 45 راكبا، ونزل منها 18 راكبا. كم راكبا بقي فيها؟', ['37', '27', '63', '33'], 1),
  Question(4, 'رياضيات', 'ما العدد التالي في النمط؟\n${ltr('2, 6, 10, 14, ...')}', ['16', '20', '18', '22'], 2),
  // الصف الرابع - علوم
  Question(4, 'علوم', 'أي مما يلي مصدر ضوء من ذاته؟', ['القمر', 'المرآة', 'الشمس', 'الكتاب'], 2),
  Question(4, 'علوم', 'ما درجة غليان الماء النقي بالدرجة المئوية عند مستوى سطح البحر؟', ['صفر', '100', '50', '200'], 1),
  Question(4, 'علوم', 'ما العضو الذي يضخ الدم في جسم الإنسان؟', ['الرئتان', 'الكبد', 'المعدة', 'القلب'], 3),
  Question(4, 'علوم', 'ما اسم العملية التي تصنع بها النباتات الخضراء غذاءها باستخدام ضوء الشمس؟', ['التنفس', 'البناء الضوئي', 'التبخر', 'الهضم'], 1),
  Question(4, 'علوم', 'أي الحيوانات التالية من الثدييات؟', ['القطة', 'الثعبان', 'الضفدع', 'السمكة'], 0),
  Question(4, 'علوم', 'ماذا يحدث للجليد عندما نسخّنه؟', ['يتحول إلى حجر', 'يزداد صلابة', 'يتحول إلى ماء سائل', 'يختفي نهائيا'], 2),
  Question(4, 'علوم', 'أي المواد التالية ينجذب إلى المغناطيس؟', ['مسمار حديدي', 'ملعقة بلاستيكية', 'قطعة خشب', 'كأس زجاجي'], 0),
  Question(4, 'علوم', 'ما أقرب كوكب إلى الشمس؟', ['الأرض', 'المريخ', 'المشتري', 'عطارد'], 3),
  // الصف الثامن - رياضيات
  Question(8, 'رياضيات', 'حل المعادلة ${ltr('3x + 5 = 20')} . ما قيمة x ؟', ['7', '3', '15', '5'], 3),
  Question(8, 'رياضيات', 'ما قيمة ${ltr('25%')} من العدد 240؟', ['50', '60', '80', '120'], 1),
  Question(8, 'رياضيات', 'مثلث قاعدته 10 سم وارتفاعه 6 سم. ما مساحته بالسنتيمتر المربع؟', ['60', '16', '30', '32'], 2),
  Question(8, 'رياضيات', 'ما قيمة العبارة ${ltr('2x + 3')} عندما ${ltr('x = 4')} ؟', ['14', '11', '9', '10'], 1),
  Question(8, 'رياضيات', 'النسبة بين عدد الأولاد وعدد البنات في صف هي ${ltr('3 : 5')} . إذا كان في الصف 40 طالبا، فكم ولدا فيه؟', ['15', '24', '25', '8'], 0),
  Question(8, 'رياضيات', 'في مثلث، قياس إحدى زواياه 50 درجة وقياس أخرى 60 درجة. ما قياس الزاوية الثالثة بالدرجات؟', ['80', '60', '90', '70'], 3),
  Question(8, 'رياضيات', 'ما الوسط الحسابي للأعداد ${ltr('4, 8, 6, 10, 12')} ؟', ['9', '8', '10', '6'], 1),
  Question(8, 'رياضيات', 'مثلث قائم الزاوية طولا ضلعيه القائمين 6 سم و8 سم. ما طول الوتر بالسنتيمتر؟', ['12', '14', '48', '10'], 3),
  // الصف الثامن - علوم
  Question(8, 'علوم', 'العدد الذري للعنصر يساوي عدد:', ['النيوترونات في النواة', 'البروتونات في النواة', 'الذرات في الجزيء', 'مستويات الطاقة'], 1),
  Question(8, 'علوم', 'ما الصيغة الكيميائية للماء؟', [ltr('CO₂'), ltr('O₂'), ltr('H₂O'), ltr('NaCl')], 2),
  Question(8, 'علوم', 'أي غاز تمتصه النباتات من الجو أثناء البناء الضوئي؟', ['الأكسجين', 'النيتروجين', 'الهيدروجين', 'ثاني أكسيد الكربون'], 3),
  Question(8, 'علوم', 'قطعت سيارة 150 كم في 3 ساعات بسرعة ثابتة. ما سرعتها بالكيلومتر لكل ساعة؟', ['450', '50', '147', '153'], 1),
  Question(8, 'علوم', 'أي جزء من الخلية يحتوي المادة الوراثية ويتحكم بنشاطها؟', ['النواة', 'الغشاء الخلوي', 'الفجوة', 'الجدار الخلوي'], 0),
  Question(8, 'علوم', 'في أي وسط لا ينتقل الصوت؟', ['الماء', 'الهواء', 'الفراغ', 'الحديد'], 2),
  Question(8, 'علوم', 'أي قيمة من قيم ${ltr('pH')} التالية تدل على محلول حمضي؟', ['7', '10', '14', '3'], 3),
  Question(8, 'علوم', 'أي مما يلي مصدر طاقة متجددة؟', ['الفحم الحجري', 'طاقة الرياح', 'النفط', 'الغاز الطبيعي'], 1),
];

Database? _db;

Future<Database> _open() async {
  if (_db != null) return _db!;
  final path = '${await getDatabasesPath()}/timss.db';
  _db = await openDatabase(path, version: 1, onCreate: (d, v) async {
    await d.execute('CREATE TABLE questions(id INTEGER PRIMARY KEY, grade INTEGER, subject TEXT, text TEXT, options TEXT, correct INTEGER)');
    await d.execute('CREATE TABLE results(id INTEGER PRIMARY KEY, name TEXT, grade INTEGER, score INTEGER, total INTEGER, date TEXT)');
    final b = d.batch();
    for (final q in bank) {
      b.insert('questions', {'grade': q.grade, 'subject': q.subject, 'text': q.text, 'options': q.options.join('|'), 'correct': q.correct});
    }
    await b.commit(noResult: true);
  });
  return _db!;
}

// يقرأ أسئلة الصف من قاعدة البيانات بترتيب عشوائي.
Future<List<Question>> loadQuestions(int grade) async {
  final rows = await (await _open()).query('questions', where: 'grade = ?', whereArgs: [grade]);
  final list = rows.map((r) => Question(r['grade'] as int, r['subject'] as String, r['text'] as String, (r['options'] as String).split('|'), r['correct'] as int)).toList();
  list.shuffle();
  return list;
}

Future<void> saveResult(String name, int grade, int score, int total) async {
  await (await _open()).insert('results', {'name': name, 'grade': grade, 'score': score, 'total': total, 'date': DateTime.now().toIso8601String()});
}

// آخر 5 نتائج محفوظة.
Future<List<Map<String, Object?>>> lastResults() async {
  return (await _open()).query('results', orderBy: 'id DESC', limit: 5);
}


void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'اختبار TIMSS',
        builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final nameController = TextEditingController();

  void start(int grade) {
    final name = nameController.text.trim();
    if (name.isEmpty || name.length > 30) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('اكتب اسمك (من 1 إلى 30 حرفا)')));
      return;
    }
    Navigator.push(context, MaterialPageRoute(builder: (_) => QuizScreen(name: name, grade: grade)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('اختبار TIMSS')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'اسم الطالب', border: OutlineInputBorder())),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: () => start(4), child: const Text('ابدأ اختبار الصف الرابع')),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: () => start(8), child: const Text('ابدأ اختبار الصف الثامن')),
            const Spacer(),
            const Text('الأسئلة أصلية بنمط TIMSS وليست أسئلة رسمية.', style: TextStyle(color: Colors.grey)),
          ]),
        ),
      );
}

class QuizScreen extends StatefulWidget {
  final String name;
  final int grade;
  const QuizScreen({super.key, required this.name, required this.grade});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Question> questions = [];
  int index = 0, score = 0;
  int? picked; // الإجابة التي اختارها الطالب (null = لم يختر بعد)

  @override
  void initState() {
    super.initState();
    loadQuestions(widget.grade).then((q) {
      if (mounted) setState(() => questions = q);
    });
  }

  Future<void> next() async {
    if (picked == questions[index].correct) score++;
    if (index + 1 < questions.length) {
      setState(() {
        index++;
        picked = null;
      });
      return;
    }
    setState(() => picked = null); // يعطّل الزر حتى لا تُحفظ النتيجة مرتين
    await saveResult(widget.name, widget.grade, score, questions.length);
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => ResultScreen(name: widget.name, score: score, total: questions.length)));
  }

  @override
  Widget build(BuildContext context) {
    if (questions.isEmpty) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final q = questions[index];
    return Scaffold(
      appBar: AppBar(title: Text('سؤال ${index + 1} من ${questions.length}  (${q.subject})')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(q.text, style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 16),
          for (var i = 0; i < q.options.length; i++)
            ListTile(
              leading: Icon(picked == i ? Icons.radio_button_checked : Icons.radio_button_unchecked),
              title: Text(q.options[i], style: const TextStyle(fontSize: 18)),
              onTap: () => setState(() => picked = i),
            ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: picked == null ? null : next,
              child: Text(index + 1 == questions.length ? 'إنهاء' : 'التالي'),
            ),
          ),
        ]),
      ),
    );
  }
}

class ResultScreen extends StatelessWidget {
  final String name;
  final int score, total;
  const ResultScreen({super.key, required this.name, required this.score, required this.total});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('النتيجة')),
        body: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(children: [
            Text(name, style: const TextStyle(fontSize: 22)),
            Text('$score من $total', style: const TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
            Text('${(score * 100 / total).round()}%', style: const TextStyle(fontSize: 22)),
            const Divider(height: 32),
            const Text('آخر النتائج المحفوظة'),
            Expanded(
              child: FutureBuilder<List<Map<String, Object?>>>(
                future: lastResults(),
                builder: (context, snap) {
                  final rows = snap.data ?? [];
                  return ListView(children: [
                    for (final r in rows) ListTile(title: Text('${r['name']} - الصف ${r['grade']}'), trailing: Text('${r['score']} / ${r['total']}')),
                  ]);
                },
              ),
            ),
            ElevatedButton(onPressed: () => Navigator.popUntil(context, (route) => route.isFirst), child: const Text('اختبار جديد')),
          ]),
        ),
      );
}
