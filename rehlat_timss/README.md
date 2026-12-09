# رحلة تيمز

تطبيق Flutter لتدريب طلاب الصف الرابع والثامن على أسئلة TIMSS في الرياضيات والعلوم. الواجهة عربية بالكامل، ويشتغل على الويب والأندرويد والآيفون.

الخلفية كلها على Supabase (قاعدة البيانات والدخول). المصحح الذكي والمدرب بيشتغلوا بـ Gemini عبر دالة Edge اسمها `ai`، ومفتاح Gemini سر على سيرفر Supabase وما بكون أبدا داخل التطبيق.

## تشغيل التطبيق على محاكي Android Studio

1. افتح المحاكي من Device Manager وانتظر لحد ما تظهر شاشة الجهاز.
2. افتح PowerShell داخل مجلد `rehlat_timss` واكتب:

```powershell
flutter pub get
flutter run
```

`flutter pub get` بينزّل الحزم اللي التطبيق محتاجها. `flutter run` بيبني التطبيق وبيشغّله على المحاكي المفتوح. إذا في أكتر من جهاز متصل، بيسألك أي واحد.

بتحتاج Flutter 3.38 أو أحدث. للتأكد: `flutter --version`.

## تشغيل نسخة الويب

```powershell
flutter run -d chrome
```

لبناء نسخة جاهزة للنشر، بدون ما تحتاج إنترنت لتحميل ملفات CanvasKit:

```powershell
flutter build web --release --no-web-resources-cdn
```

الناتج بيطلع داخل `build/web`.

## الاختبارات والفحص

```powershell
flutter analyze
flutter test
```

`flutter analyze` بيفحص الكود وبيدور على الأخطاء. `flutter test` بيشغّل اختبارات الواجهة بخادم وهمي، يعني ما بتحتاج إنترنت ولا حساب Supabase.

## إعداد Supabase

شغّل ملفات `supabase/sql` بنفس الترتيب، كل ملف مرة واحدة، من SQL Editor بلوحة Supabase:

1. `01_schema.sql`: الجداول والصلاحيات والدوال.
2. `02_content.sql`: بنك الأسئلة (120 سؤال).
3. `03_ai.sql`: جداول وصلاحيات المصحح الذكي.
4. `04_summary_answer_id.sql`: بيضيف رقم الإجابة لملخص الامتحان، وبدونه زر تصحيح المقالي بشاشة النتيجة ما بلاقي الإجابة.

بعدها:

1. من Edge Functions انشر الدالة `supabase/functions/ai/index.ts` باسم `ai`.
2. من Edge Function Secrets أضف سر باسم `GEMINI_API_KEY`.
3. من Authentication فعّل Confirm email، وضبط SMTP لإرسال الإيميلات.
4. بقالب البريد، استعمل `{{ .Token }}` عشان الكود يوصل الطالب كأرقام.

حساب المعلم هو الإيميل `thesat.org@gmail.com`.

## ربط التطبيق بمشروع Supabase

القيم الافتراضية بملف `lib/config.dart`. المفتاح هناك هو المفتاح العام (publishable) فقط، وهو مصمم يكون ظاهر بالتطبيق لأن حماية البيانات بتتم من قواعد RLS بقاعدة البيانات. لا تحط مفتاح `secret` ولا `service_role` بالتطبيق أبدا.

لو بدك مشروع غير هاد، بدّل القيم وقت التشغيل بدون ما تعدّل الكود:

```powershell
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_xxxx
```

## تغيير الأسئلة

الأسئلة مكتوبة بملف `tool/question_bank.py`. بعد ما تعدّل فيه شغّل:

```powershell
python tool/build_content_sql.py
```

هاد بيفحص البنك وبيكتب `supabase/sql/02_content.sql` من جديد، وبعدها تشغّله بـ SQL Editor. لا تعدّل `02_content.sql` يدويا لأنه بينكتب فوقه.

المجسمات الثلاثية الأبعاد بمجلد `assets/models`، وبتتولد بـ `python -I tool/build_models.py`.

## بنية الكود

```
lib/core        الاتصال بـ Supabase، النماذج، الحالة، الألوان
lib/features    الشاشات: دخول، امتحان، نتيجة، أخطاء، تحديات، مختبر، لعبة، معلم
lib/widgets     عناصر مشتركة، منها عارض المجسمات
supabase/sql    السكربتات بالترتيب
supabase/tests  اختبارات قاعدة البيانات (run_tests.sh)
```
