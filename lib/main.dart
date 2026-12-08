import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

// كل سؤال: [النص، الخيار 1، الخيار 2، الخيار 3، الخيار 4، رقم الإجابة الصحيحة]
List grade4 = [
  ['كم يساوي 345 + 278 ؟', '613', '623', '633', '523', 1],
  ['كم يساوي 6 × 7 ؟', '48', '36', '42', '49', 2],
  ['أي كسر يساوي النصف؟', '1/4', '2/3', '3/5', '2/4', 3],
  ['مستطيل طوله 8 سم وعرضه 5 سم. كم محيطه بالسنتيمتر؟', '13', '26', '40', '30', 1],
  ['ما أكبر عدد؟', '4069', '4690', '4906', '4096', 2],
  ['12 قلما وزعت بالتساوي على 4 أطفال. كم قلما أخذ كل طفل؟', '3', '4', '8', '16', 0],
  ['في الحافلة 45 راكبا ونزل 18. كم راكبا بقي؟', '37', '27', '63', '33', 1],
  ['ما العدد الذي يأتي بعد 2 ثم 6 ثم 10 ثم 14 ؟', '16', '20', '18', '22', 2],
  ['أي مما يلي يعطي ضوءا من نفسه؟', 'القمر', 'المرآة', 'الشمس', 'الكتاب', 2],
  ['عند كم درجة مئوية يغلي الماء؟', 'صفر', '100', '50', '200', 1],
  ['ما العضو الذي يضخ الدم في الجسم؟', 'الرئتان', 'الكبد', 'المعدة', 'القلب', 3],
  ['كيف تصنع النباتات غذاءها؟', 'التنفس', 'البناء الضوئي', 'التبخر', 'الهضم', 1],
  ['أي حيوان من الثدييات؟', 'القطة', 'الثعبان', 'الضفدع', 'السمكة', 0],
  ['ماذا يحدث للجليد عندما نسخنه؟', 'يصبح حجرا', 'يزداد صلابة', 'يصبح ماء', 'يختفي نهائيا', 2],
  ['أي شيء ينجذب إلى المغناطيس؟', 'مسمار حديد', 'ملعقة بلاستيك', 'قطعة خشب', 'كأس زجاج', 0],
  ['ما أقرب كوكب إلى الشمس؟', 'الأرض', 'المريخ', 'المشتري', 'عطارد', 3],
];

List grade8 = [
  ['إذا كان 3x + 5 = 20 فكم قيمة x ؟', '7', '3', '15', '5', 3],
  ['كم يساوي ربع العدد 240 ؟', '50', '60', '80', '120', 1],
  ['مثلث قاعدته 10 سم وارتفاعه 6 سم. كم مساحته بالسنتيمتر المربع؟', '60', '16', '30', '32', 2],
  ['كم قيمة 2x + 3 إذا كان x يساوي 4 ؟', '14', '11', '9', '10', 1],
  ['في صف 40 طالبا، ولكل 3 أولاد يوجد 5 بنات. كم عدد الأولاد؟', '15', '24', '25', '8', 0],
  ['في مثلث زاويتان 50 و60 درجة. كم الزاوية الثالثة؟', '80', '60', '90', '70', 3],
  ['ما الوسط الحسابي للأعداد 4 و8 و6 و10 و12 ؟', '9', '8', '10', '6', 1],
  ['مثلث قائم ضلعاه 6 سم و8 سم. كم طول الوتر بالسنتيمتر؟', '12', '14', '48', '10', 3],
  ['العدد الذري للعنصر يساوي عدد:', 'النيوترونات', 'البروتونات', 'الذرات', 'الجزيئات', 1],
  ['ما صيغة الماء الكيميائية؟', 'CO2', 'O2', 'H2O', 'NaCl', 2],
  ['أي غاز تأخذه النباتات من الهواء لتصنع غذاءها؟', 'الأكسجين', 'النيتروجين', 'الهيدروجين', 'ثاني أكسيد الكربون', 3],
  ['سيارة قطعت 150 كم في 3 ساعات. كم سرعتها بالكيلومتر في الساعة؟', '450', '50', '147', '153', 1],
  ['أي جزء في الخلية يتحكم بنشاطها؟', 'النواة', 'الغشاء', 'الفجوة', 'الجدار', 0],
  ['أين لا ينتقل الصوت؟', 'الماء', 'الهواء', 'الفراغ', 'الحديد', 2],
  ['أي رقم حموضة يدل على مادة حمضية؟', '7', '10', '14', '3', 3],
  ['أي مصدر طاقة متجدد؟', 'الفحم', 'الرياح', 'النفط', 'الغاز', 1],
];

void main() {
  runApp(MaterialApp(home: Directionality(textDirection: TextDirection.rtl, child: QuizApp())));
}

class QuizApp extends StatefulWidget {
  @override
  State<QuizApp> createState() => _QuizAppState();
}

class _QuizAppState extends State<QuizApp> {
  TextEditingController nameBox = TextEditingController();
  String page = 'start'; // الشاشة الحالية: start أو quiz أو result
  List questions = [];
  int number = 0; // رقم السؤال الحالي
  int score = 0;
  List results = []; // النتائج المقروءة من قاعدة البيانات

  // تبدأ الاختبار إذا كتب الطالب اسمه
  void start(List chosen) {
    if (nameBox.text.trim() == '') return;
    setState(() {
      questions = chosen;
      number = 0;
      score = 0;
      page = 'quiz';
    });
  }

  // تصحح الإجابة وتنتقل للسؤال التالي أو للنتيجة
  void answer(int choice) async {
    if (choice == questions[number][5]) score++;
    if (number < questions.length - 1) {
      setState(() => number++);
      return;
    }
    Database db = await openDatabase('timss.db', version: 1, onCreate: (db, v) {
      return db.execute('CREATE TABLE results (name TEXT, score INTEGER)');
    });
    await db.insert('results', {'name': nameBox.text.trim(), 'score': score});
    List rows = await db.query('results');
    setState(() {
      results = rows;
      page = 'result';
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (page == 'start') {
      body = Column(children: [
        TextField(controller: nameBox, decoration: InputDecoration(labelText: 'اسم الطالب')),
        ElevatedButton(onPressed: () => start(grade4), child: Text('اختبار الصف الرابع')),
        ElevatedButton(onPressed: () => start(grade8), child: Text('اختبار الصف الثامن')),
      ]);
    } else if (page == 'quiz') {
      List q = questions[number];
      body = Column(children: [
        Text('سؤال ${number + 1} من ${questions.length}'),
        Text(q[0], style: TextStyle(fontSize: 22)),
        for (int i = 0; i < 4; i++)
          ElevatedButton(onPressed: () => answer(i), child: Text(q[i + 1])),
      ]);
    } else {
      body = Column(children: [
        Text('${nameBox.text}: علامتك $score من ${questions.length}', style: TextStyle(fontSize: 24)),
        ElevatedButton(onPressed: () => setState(() => page = 'start'), child: Text('رجوع')),
        Text('كل النتائج المحفوظة:'),
        for (Map r in results) Text('${r['name']}: ${r['score']}'),
      ]);
    }
    return Scaffold(
      appBar: AppBar(title: Text('اختبار TIMSS')),
      body: Padding(padding: EdgeInsets.all(20), child: SingleChildScrollView(child: body)),
    );
  }
}
