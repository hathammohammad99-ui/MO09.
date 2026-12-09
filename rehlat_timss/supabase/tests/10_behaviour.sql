-- فحص سلوكي كامل للقاعدة. يعمل على قاعدة محلية فيها 00_auth_stub و01_schema و02_content.
\set ON_ERROR_STOP on
\set QUIET on
\pset tuples_only on
create or replace function pg_temp.expect_error(p_sql text, p_msg text) returns void language plpgsql as $$
begin
  begin
    execute p_sql;
  exception when others then
    if sqlerrm like '%' || p_msg || '%' then return; end if;
    raise exception 'FAIL: توقعت % لكن حصلت %', p_msg, sqlerrm;
  end;
  raise exception 'FAIL: كان المفروض أن يفشل بـ % : %', p_msg, p_sql;
end $$;

truncate auth.users cascade;

-- تسجيل: يقبل طالبا صحيحا، يرفض اسما ثنائيا وصفا غير صالح ومدرسة فارغة.
insert into auth.users (id, email, raw_user_meta_data, email_confirmed_at) values
 ('00000000-0000-0000-0000-000000000001', 's1@x.com', '{"full_name":"أحمد محمد علي","grade":8,"school":"مدرسة الأمل"}', now()),
 ('00000000-0000-0000-0000-000000000002', 's2@x.com', '{"full_name":"سلمى خالد يوسف","grade":4,"school":"مدرسة النور"}', now()),
 ('00000000-0000-0000-0000-0000000000a1', 'THESAT.org@gmail.com', '{"full_name":"محمد العناتي"}', now());
select pg_temp.expect_error($q$insert into auth.users (email, raw_user_meta_data) values ('b1@x.com','{"full_name":"أحمد محمد","grade":8,"school":"م"}')$q$, 'three_part_name_required');
select pg_temp.expect_error($q$insert into auth.users (email, raw_user_meta_data) values ('b2@x.com','{"full_name":"أحمد محمد علي","grade":6,"school":"م"}')$q$, 'grade_required');
select pg_temp.expect_error($q$insert into auth.users (email, raw_user_meta_data) values ('b3@x.com','{"full_name":"أحمد محمد علي","grade":4}')$q$, 'school_required');
-- محاولة تسجيل نفسه معلما عبر بيانات التسجيل لا تنجح.
insert into auth.users (id, email, raw_user_meta_data) values ('00000000-0000-0000-0000-000000000009','fake@x.com','{"role":"teacher","full_name":"مدعي كاذب جدا","grade":4,"school":"مدرسة"}');
do $$ begin
  assert (select role from public.profiles where id='00000000-0000-0000-0000-000000000009') = 'student', 'role spoof';
  assert (select role from public.profiles where id='00000000-0000-0000-0000-0000000000a1') = 'teacher', 'teacher not set';
end $$;

-- ===== الطالب الأول (الصف الثامن) =====
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001', false);

-- لا قراءة مباشرة لجدول الأسئلة ولا كتابة مباشرة.
do $$ begin assert (select count(*) from public.questions) = 0, 'student sees questions'; end $$;
select pg_temp.expect_error($q$update public.profiles set xp = 99999$q$, 'permission denied');
select pg_temp.expect_error($q$insert into public.answers (attempt_id, student_id, question_id, answer, time_ms) values (gen_random_uuid(), auth.uid(), 'g8m01', '0', 1)$q$, 'permission denied');
select pg_temp.expect_error($q$select public.teacher_overview()$q$, 'not_teacher');

create temp table ctx (k text primary key, v jsonb);
grant all on ctx to authenticated;
insert into ctx select 'exam', public.start_exam('mixed');
do $$
declare v jsonb := (select v from ctx where k='exam');
begin
  assert jsonb_array_length(v->'questions') = 10, 'عدد الأسئلة';
  assert (select count(*) from jsonb_array_elements(v->'questions') q where q->>'subject'='math') = 5, '5 رياضيات';
  assert (select count(*) from jsonb_array_elements(v->'questions') q where q->>'subject'='science') = 5, '5 علوم';
  assert not (v::text like '%"answer"%'), 'الإجابة تسربت';
  assert not (v::text like '%"explanation"%'), 'الشرح تسرب قبل الإجابة';
  assert not (v::text like '%rubric%'), 'المعيار تسرب';
end $$;

-- أجب عن كل الأسئلة غير المقالية: نصفها صحيح بالتناوب (الصحيح نقرؤه كمالك).
reset role;
create temp table keyq as select id, type, answer from public.questions;
grant all on keyq to authenticated;
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001', false);

do $$
declare
  v jsonb := (select v from ctx where k='exam');
  att uuid := (v->>'attempt_id')::uuid;
  q jsonb; i int := 0; r jsonb; k record; ans text;
begin
  for q in select * from jsonb_array_elements(v->'questions') loop
    i := i + 1;
    select * into k from keyq where id = q->>'id';
    if k.type = 'essay' then
      r := public.submit_answer(att, q->>'id', 'إجابة مقالية تجريبية طويلة بما يكفي', 15000);
      assert (r->>'pending')::boolean, 'المقالي لازم يكون معلقا';
      assert not (r ? 'is_correct'), 'المقالي يكشف النتيجة';
    else
      ans := case when i % 2 = 0 then k.answer when k.type = 'mcq' then ((k.answer::int + 1) % 3)::text else '999' end;
      r := public.submit_answer(att, q->>'id', ans, 8000 + i * 100);
      assert (r->>'is_correct')::boolean = (i % 2 = 0), 'تصحيح خاطئ لـ ' || (q->>'id');
      assert r->>'explanation' is not null, 'الشرح مفقود';
      if (r->>'is_correct')::boolean then assert (r->>'xp')::int = 10, 'نقاط الصحيح'; end if;
    end if;
  end loop;
  -- لا يسمح بالإجابة مرتين
  perform pg_temp.expect_error(format('select public.submit_answer(%L, %L, %L, 1)', att, v->'questions'->0->>'id', '1'), 'already_answered');
end $$;

insert into ctx select 'summary', public.finish_attempt((select (v->>'attempt_id')::uuid from ctx where k='exam'));
do $$
declare s jsonb := (select v from ctx where k='summary');
begin
  assert (s->>'finished_at') is not null;
  assert (s->>'bonus_xp')::int = 20, 'مكافأة إنهاء الامتحان 20';
  assert jsonb_array_length(s->'items') = 10;
  raise notice 'النتيجة: % من %، نقاط الخبرة %', s->>'score', s->>'max_score', s->>'total_xp';
end $$;
select pg_temp.expect_error($q$select public.submit_answer((select (v->>'attempt_id')::uuid from ctx where k='exam'), 'g8m01', '1', 1)$q$, 'attempt_finished');

-- لوحة الطالب ودفتر الأخطاء
do $$
declare d jsonb := public.my_dashboard(); m jsonb := public.my_mistakes();
begin
  assert (d->'profile'->>'xp')::int > 0, 'xp';
  assert (d->>'exams_done')::int = 1;
  assert jsonb_array_length(d->'domains') = 8, 'مجالات الصف الثامن 8';
  assert jsonb_array_length(m) >= 3, 'أخطاء الدفتر';
  raise notice 'أخطاء مفتوحة: %', jsonb_array_length(m);
end $$;

-- إعادة محاولة خطأ: خاطئة لا تغلق، صحيحة تغلق وتعطي 5 نقاط.
reset role;
create temp table wrong1 as
  select a.question_id, k.answer from public.answers a join keyq k on k.id = a.question_id
  where a.student_id='00000000-0000-0000-0000-000000000001' and a.is_correct = false and k.type <> 'essay' limit 1;
grant all on wrong1 to authenticated;
set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000001', false);
do $$
declare w record; r jsonb; xp0 int; xp1 int;
begin
  select * into w from wrong1;
  r := public.retry_mistake(w.question_id, case when (select type from keyq where id = w.question_id) = 'mcq' then ((w.answer::int + 1) % 3)::text else '999' end);
  assert not (r->>'is_correct')::boolean and r->>'explanation' is null, 'خاطئة تكشف الحل';
  xp0 := (public.my_dashboard()->'profile'->>'xp')::int;
  r := public.retry_mistake(w.question_id, w.answer);
  assert (r->>'is_correct')::boolean;
  xp1 := (public.my_dashboard()->'profile'->>'xp')::int;
  assert xp1 = xp0 + 5, 'نقاط التصحيح';
  perform pg_temp.expect_error(format('select public.retry_mistake(%L, %L)', w.question_id, w.answer), 'mistake_not_found');
end $$;

-- ===== الطالب الثاني لا يرى بيانات الأول =====
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-000000000002', false);
do $$ begin
  assert (select count(*) from public.answers) = 0, 'تسرب إجابات';
  assert (select count(*) from public.profiles) = 1, 'تسرب ملفات';
  assert (select count(*) from public.attempts) = 0, 'تسرب محاولات';
end $$;
select pg_temp.expect_error($q$select public.attempt_summary((select (v->>'attempt_id')::uuid from ctx where k='exam'))$q$, 'attempt_not_found');
select pg_temp.expect_error($q$select public.start_exam('chemistry')$q$, 'bad_subject');
do $$
declare v jsonb := public.start_exam('math'); q jsonb;
begin
  select e into q from jsonb_array_elements(v->'questions') e where e->>'type'='mcq' limit 1;
  perform pg_temp.expect_error(format('select public.submit_answer(%L, %L, %L, 1)', v->>'attempt_id', q->>'id', 'x'), 'bad_answer');
  perform pg_temp.expect_error(format('select public.submit_answer(%L, %L, %L, 1)', v->>'attempt_id', q->>'id', '7'), 'bad_answer');
  perform pg_temp.expect_error(format('select public.submit_answer(%L, %L, %L, 1)', v->>'attempt_id', q->>'id', ''), 'empty_answer');
end $$;

-- إعادة الامتحان تعطي أسئلة مختلفة (الصف الرابع: 30 رياضيات و30 علوم).
insert into ctx select 'g4a', public.start_exam('mixed');
do $$
declare att uuid := (select (v->>'attempt_id')::uuid from ctx where k='g4a'); q jsonb;
begin
  for q in select * from jsonb_array_elements((select v->'questions' from ctx where k='g4a')) loop
    perform public.submit_answer(att, q->>'id', case when q->>'type'='mcq' then '0' when q->>'type'='numeric' then '1' else 'x' end, 1000);
  end loop;
  perform public.finish_attempt(att);
end $$;
insert into ctx select 'g4b', public.start_exam('mixed');
do $$
declare a text[]; b text[];
begin
  select array_agg(q->>'id') into a from jsonb_array_elements((select v->'questions' from ctx where k='g4a')) q;
  select array_agg(q->>'id') into b from jsonb_array_elements((select v->'questions' from ctx where k='g4b')) q;
  assert not (a && b), 'الامتحان الثاني كرر أسئلة الأول رغم توفر غيرها: ' || a::text || ' / ' || b::text;
  assert (select bool_and(q->>'id' like 'g4%') from jsonb_array_elements((select v->'questions' from ctx where k='g4b')) q), 'سؤال من صف آخر';
end $$;

-- مختبر وتحديات
do $$ begin
  perform public.record_lab_visit('plant_cell');
  perform public.record_lab_visit('volcano');
  perform public.record_lab_visit('circuit');
  perform pg_temp.expect_error($q$select public.record_lab_visit('hacker')$q$, 'bad_model');
end $$;
do $$
declare c jsonb; r jsonb;
begin
  c := (select e from jsonb_array_elements(public.my_dashboard()->'challenges') e where e->>'key'='weekly_lab');
  assert (c->>'progress')::int = 3 and not (c->>'claimed')::boolean, 'تقدم المختبر';
  r := public.claim_challenge('weekly_lab');
  assert (r->>'xp')::int = 50;
  perform pg_temp.expect_error($q$select public.claim_challenge('weekly_lab')$q$, 'challenge_already_claimed');
  perform pg_temp.expect_error($q$select public.claim_challenge('weekly_escape')$q$, 'challenge_not_complete');
  perform pg_temp.expect_error($q$select public.claim_challenge('nope')$q$, 'challenge_not_found');
end $$;

-- لعبة الهروب
insert into ctx select 'game', public.start_exam('game');
do $$
declare v jsonb := (select v from ctx where k='game'); att uuid := (v->>'attempt_id')::uuid; q jsonb; k record; s jsonb;
begin
  assert jsonb_array_length(v->'questions') = 16, 'اللعبة 16 سؤالا';
  assert not exists (select 1 from jsonb_array_elements(v->'questions') x where x->>'type' <> 'mcq'), 'اللعبة اختيار فقط';
  for q in select * from jsonb_array_elements(v->'questions') loop
    select * into k from keyq where id = q->>'id';
    perform public.submit_answer(att, q->>'id', k.answer, 3000);
  end loop;
  s := public.finish_attempt(att);
  assert (s->>'won')::boolean, 'فوز اللعبة';
  assert (s->>'bonus_xp')::int = 40;
end $$;
do $$ begin assert (select (e->>'progress')::int from jsonb_array_elements(public.my_dashboard()->'challenges') e where e->>'key'='weekly_escape') = 1; end $$;

-- ===== المعلم =====
reset role;
-- محاكاة مصحح الذكاء الاصطناعي (اتصال الخادم): يصحح مقالي الطالب الأول.
do $$
declare a record; r jsonb;
begin
  for a in select id from public.answers where student_id='00000000-0000-0000-0000-000000000001'
     and question_id in (select id from public.questions where type='essay') loop
    r := private.apply_essay_grade(a.id, 1.5, '{"summary":"جيد"}'::jsonb);
    assert (r->>'points')::numeric = 1.5, 'تقريب نصف علامة';
    r := private.apply_essay_grade(a.id, 2, '{"summary":"مرة ثانية"}'::jsonb);
    assert (r->>'already_graded')::boolean, 'تصحيح مزدوج';
  end loop;
end $$;
do $$ begin
  perform pg_temp.expect_error(format('select private.apply_essay_grade(%s, 1, ''{}'')', (select a.id from public.answers a join public.questions q on q.id=a.question_id where q.type='mcq' limit 1)), 'not_essay');
  perform pg_temp.expect_error('select private.apply_essay_grade(-5, 1, ''{}'')', 'answer_not_found');
end $$;
do $$ begin
  assert (select count(*) from public.answers where student_id='00000000-0000-0000-0000-000000000001' and points = 1.5) = 2, 'تصحيح المقالي';
  assert (select score from public.attempts where id = (select (v->>'attempt_id')::uuid from ctx where k='exam')) > 0;
end $$;

set role authenticated;
select set_config('request.jwt.claim.sub','00000000-0000-0000-0000-0000000000a1', false);
do $$
declare o jsonb := public.teacher_overview(); s jsonb;
begin
  assert jsonb_array_length(o->'students') = 3, 'المعلم يرى كل الطلاب';
  assert jsonb_array_length(o->'common_mistakes') > 0, 'أخطاء شائعة';
  assert jsonb_array_length(o->'domains') = 14;
  s := public.teacher_student('00000000-0000-0000-0000-000000000001');
  assert jsonb_array_length(s->'attempts') = 1;
  assert (select count(*) from public.answers) > 0, 'المعلم يقرأ الإجابات';
  assert (select count(*) from public.questions) = 120, 'المعلم يقرأ الأسئلة';
  perform pg_temp.expect_error($q$select public.start_exam('math')$q$, 'not_student');
end $$;

-- المستخدم غير المسجل (anon) لا يصل لشيء.
reset role;
set role anon;
select pg_temp.expect_error($q$select * from public.profiles$q$, 'permission denied');
select pg_temp.expect_error($q$select public.my_role()$q$, 'permission denied');
reset role;
\echo 'كل الفحوصات نجحت'
