/// إعدادات الاتصال بـ Supabase. المفتاح هنا هو المفتاح العام (publishable) فقط،
/// وحماية البيانات تتم من قواعد قاعدة البيانات نفسها، فلا يعد المفتاح سرا.
const String supabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://vdintmjduajjwjcmxzww.supabase.co',
);

const String supabaseKey = String.fromEnvironment(
  'SUPABASE_KEY',
  defaultValue: 'sb_publishable_MVNLai3jIG9ZF8gHARpKuQ_CBcU5pEk',
);

/// اسم التطبيق الظاهر للطلاب.
const String appName = 'رحلة تيمز';
