import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

// كل سؤال: [النص، 4 خيارات، رقم الجواب الصح]
List questions = [
  ['كم يساوي 345 + 278 ؟', '613', '623', '633', '523', 1],
  ['كم يساوي 6 × 7 ؟', '48', '36', '42', '49', 2],
  ['أي كسر يساوي النصف؟', '1/4', '2/3', '3/5', '2/4', 3],
  ['في الحافلة 45 راكبا ونزل 18. كم راكبا بقي؟', '37', '27', '63', '33', 1],
  ['أي مما يلي يعطي ضوءا من نفسه؟', 'القمر', 'المرآة', 'الشمس', 'الكتاب', 2],
  ['ما العضو الذي يضخ الدم في الجسم؟', 'الرئتان', 'الكبد', 'المعدة', 'القلب', 3],
  ['أي حيوان من الثدييات؟', 'القطة', 'الثعبان', 'الضفدع', 'السمكة', 0],
  ['ما أقرب كوكب إلى الشمس؟', 'الأرض', 'المريخ', 'المشتري', 'عطارد', 3],
  ['إذا كان 3x + 5 = 20 فكم قيمة x ؟', '7', '3', '15', '5', 3],
  ['كم يساوي ربع العدد 240 ؟', '50', '60', '80', '120', 1],
  ['في مثلث زاويتان 50 و60 درجة. كم الزاوية الثالثة؟', '80', '60', '90', '70', 3],
  ['ما الوسط الحسابي للأعداد 4 و8 و6 و10 و12 ؟', '9', '8', '10', '6', 1],
  ['ما صيغة الماء الكيميائية؟', 'CO2', 'O2', 'H2O', 'NaCl', 2],
  ['سيارة قطعت 150 كم في 3 ساعات. كم سرعتها بالكيلومتر في الساعة؟', '450', '50', '147', '153', 1],
  ['أين لا ينتقل الصوت؟', 'الماء', 'الهواء', 'الفراغ', 'الحديد', 2],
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
  TextEditingController name = TextEditingController();
  int number = -1; // -1 يعني شاشة الاسم
  int score = 0;

  void answer(int choice) async {
    if (choice == questions[number][5]) score++;
    if (number == questions.length - 1) {
      // آخر سؤال: احفظ الاسم والعلامة في قاعدة البيانات
      Database db = await openDatabase('timss.db', version: 1,
          onCreate: (db, v) => db.execute('CREATE TABLE results (name TEXT, score INTEGER)'));
      await db.insert('results', {'name': name.text, 'score': score});
    }
    setState(() => number++);
  }

  @override
  Widget build(BuildContext context) {
    Widget body;
    if (number == -1) {
      // شاشة الإدخال
      body = Column(children: [
        TextField(controller: name, decoration: InputDecoration(labelText: 'اسم الطالب')),
        ElevatedButton(onPressed: () { if (name.text != '') setState(() => number = 0); }, child: Text('ابدأ')),
      ]);
    } else if (number < questions.length) {
      // شاشة السؤال
      List q = questions[number];
      body = Column(children: [
        Text('سؤال ${number + 1}: ${q[0]}', style: TextStyle(fontSize: 22)),
        for (int i = 0; i < 4; i++) ElevatedButton(onPressed: () => answer(i), child: Text(q[i + 1])),
      ]);
    } else {
      // شاشة النتيجة
      body = Text('${name.text}: علامتك $score من ${questions.length}', style: TextStyle(fontSize: 24));
    }
    return Scaffold(appBar: AppBar(title: Text('اختبار TIMSS')), body: Padding(padding: EdgeInsets.all(20), child: body));
  }
}
