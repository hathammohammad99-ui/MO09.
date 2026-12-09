-- رحلة تيمز: قاعدة البيانات الكاملة.
-- يلصق هذا الملف مرة واحدة في SQL Editor في لوحة Supabase ثم يضغط Run.
-- الملف آمن للتشغيل أكثر من مرة: يحذف الدوال ويعيد إنشاءها، ولا يحذف بيانات الطلاب.

create extension if not exists pgcrypto;

create schema if not exists private;
revoke all on schema private from public, anon, authenticated;

-- ============================================================
-- الجداول
-- ============================================================

create table if not exists public.teacher_emails (
  email text primary key check (email = lower(email))
);
alter table public.teacher_emails enable row level security;

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  role text not null check (role in ('student', 'teacher')),
  full_name text not null check (length(trim(full_name)) between 3 and 120),
  grade smallint check (grade in (4, 8)),
  school text check (school is null or length(trim(school)) between 2 and 120),
  xp integer not null default 0 check (xp >= 0),
  created_at timestamptz not null default now(),
  constraint student_has_grade check (role <> 'student' or (grade is not null and school is not null))
);
alter table public.profiles enable row level security;

create table if not exists public.domains (
  key text primary key,
  grade smallint not null check (grade in (4, 8)),
  subject text not null check (subject in ('math', 'science')),
  name_ar text not null,
  tip_ar text not null,
  sort_order smallint not null default 0
);
alter table public.domains enable row level security;

create table if not exists public.questions (
  id text primary key,
  grade smallint not null check (grade in (4, 8)),
  subject text not null check (subject in ('math', 'science')),
  domain text not null references public.domains (key),
  cognitive text not null check (cognitive in ('knowing', 'applying', 'reasoning')),
  type text not null check (type in ('mcq', 'numeric', 'essay')),
  prompt text not null,
  choices jsonb,
  answer text not null,
  accepted jsonb not null default '[]'::jsonb,
  unit text,
  rubric text,
  explanation text not null,
  model3d text,
  points smallint not null default 1 check (points between 1 and 2),
  constraint mcq_has_choices check (type <> 'mcq' or jsonb_array_length(choices) between 3 and 4),
  constraint essay_has_rubric check (type <> 'essay' or rubric is not null)
);
alter table public.questions enable row level security;

create table if not exists public.attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles (id) on delete cascade,
  grade smallint not null,
  subject text not null check (subject in ('math', 'science', 'mixed', 'game')),
  question_ids text[] not null,
  started_at timestamptz not null default now(),
  finished_at timestamptz,
  score numeric(5, 1),
  max_score numeric(5, 1),
  bonus_xp integer not null default 0,
  won boolean
);
create index if not exists attempts_student_idx on public.attempts (student_id, started_at desc);
alter table public.attempts enable row level security;

create table if not exists public.answers (
  id bigint generated always as identity primary key,
  attempt_id uuid not null references public.attempts (id) on delete cascade,
  student_id uuid not null references public.profiles (id) on delete cascade,
  question_id text not null references public.questions (id),
  answer text not null,
  is_correct boolean,
  points numeric(3, 1),
  xp integer not null default 0,
  time_ms integer not null check (time_ms >= 0),
  ai_feedback jsonb not null default '{}'::jsonb,
  corrected_at timestamptz,
  created_at timestamptz not null default now(),
  unique (attempt_id, question_id)
);
create index if not exists answers_student_idx on public.answers (student_id, created_at desc);
create index if not exists answers_question_idx on public.answers (question_id);
alter table public.answers enable row level security;

create table if not exists public.lab_visits (
  id bigint generated always as identity primary key,
  student_id uuid not null references public.profiles (id) on delete cascade,
  model_key text not null,
  visited_at timestamptz not null default now()
);
create index if not exists lab_visits_student_idx on public.lab_visits (student_id, visited_at desc);
alter table public.lab_visits enable row level security;

create table if not exists public.challenge_claims (
  student_id uuid not null references public.profiles (id) on delete cascade,
  challenge_key text not null,
  period_start date not null,
  xp integer not null,
  claimed_at timestamptz not null default now(),
  primary key (student_id, challenge_key, period_start)
);
alter table public.challenge_claims enable row level security;

-- ============================================================
-- دوال مساعدة خاصة (غير مكشوفة للتطبيق)
-- ============================================================

create or replace function private.is_teacher()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.profiles p
    join auth.users u on u.id = p.id
    where p.id = auth.uid()
      and p.role = 'teacher'
      and u.email_confirmed_at is not null
  );
$$;

create or replace function private.level_for(p_xp integer)
returns integer
language sql
immutable
as $$
  select floor(sqrt(greatest(p_xp, 0) / 50.0))::integer + 1;
$$;

-- يوحد الإجابة الرقمية: أرقام عربية إلى إنجليزية، فاصلة عشرية، حذف المسافات.
create or replace function private.normalize_answer(p_text text)
returns text
language sql
immutable
as $$
  select lower(
    regexp_replace(
      translate(coalesce(p_text, ''), '٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹٫,', '01234567890123456789..'),
      '\s+', '', 'g'
    )
  );
$$;

create or replace function private.answer_matches(p_question public.questions, p_answer text)
returns boolean
language plpgsql
immutable
as $$
declare
  v_given text := private.normalize_answer(p_answer);
  v_option text;
begin
  if p_question.type = 'mcq' then
    return v_given = p_question.answer;
  end if;

  for v_option in
    select p_question.answer
    union all
    select jsonb_array_elements_text(p_question.accepted)
  loop
    v_option := private.normalize_answer(v_option);
    if v_given = v_option then
      return true;
    end if;
    if v_given ~ '^-?[0-9]+(\.[0-9]+)?$' and v_option ~ '^-?[0-9]+(\.[0-9]+)?$'
       and v_given::numeric = v_option::numeric then
      return true;
    end if;
  end loop;
  return false;
end;
$$;

create or replace function private.valid_choice(p_question public.questions, p_answer text)
returns boolean
language sql
immutable
as $$
  select coalesce(p_answer ~ '^[0-9]$' and p_answer::integer < jsonb_array_length(p_question.choices), false);
$$;

create or replace function private.local_today()
returns date
language sql
stable
as $$
  select (now() at time zone 'Asia/Amman')::date;
$$;

-- الأسبوع في الأردن يبدأ يوم الأحد.
create or replace function private.local_week_start()
returns date
language sql
stable
as $$
  select private.local_today() - extract(dow from private.local_today())::integer;
$$;

create or replace function private.local_start(p_day date)
returns timestamptz
language sql
stable
as $$
  select (p_day::timestamp at time zone 'Asia/Amman');
$$;

create or replace function private.question_public(p_question public.questions)
returns jsonb
language sql
stable
as $$
  select jsonb_build_object(
    'id', p_question.id,
    'subject', p_question.subject,
    'domain', p_question.domain,
    'domain_name', (select d.name_ar from public.domains d where d.key = p_question.domain),
    'cognitive', p_question.cognitive,
    'type', p_question.type,
    'prompt', p_question.prompt,
    'choices', p_question.choices,
    'unit', p_question.unit,
    'model3d', p_question.model3d,
    'points', p_question.points
  );
$$;

create or replace function private.correct_answer_text(p_question public.questions)
returns text
language sql
stable
as $$
  select case
    when p_question.type = 'mcq' then p_question.choices ->> (p_question.answer::integer)
    when p_question.unit is not null then p_question.answer || ' ' || p_question.unit
    else p_question.answer
  end;
$$;

create or replace function private.add_xp(p_student uuid, p_xp integer)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.profiles set xp = xp + greatest(p_xp, 0) where id = p_student;
$$;

-- يختار أسئلة لم يرها الطالب أولا، ثم الأقل ظهورا، بترتيب عشوائي.
create or replace function private.pick_questions(
  p_student uuid,
  p_grade smallint,
  p_subject text,
  p_total integer,
  p_essays integer,
  p_mcq_only boolean default false
)
returns text[]
language sql
volatile
security definer
set search_path = ''
as $$
  with seen as (
    select a.question_id, count(*) as times
    from public.answers a
    where a.student_id = p_student
    group by a.question_id
  ),
  pool as (
    select q.id, q.type, coalesce(s.times, 0) as times, random() as r
    from public.questions q
    left join seen s on s.question_id = q.id
    where q.grade = p_grade
      and q.subject = p_subject
      and (not p_mcq_only or q.type = 'mcq')
  ),
  essays as (
    select id from pool where type = 'essay' order by times, r limit greatest(p_essays, 0)
  ),
  others as (
    select id from pool where type <> 'essay'
    order by times, r
    limit p_total - (select count(*) from essays)
  )
  select coalesce(array_agg(id order by random()), '{}')
  from (select id from essays union all select id from others) picked;
$$;

create or replace function private.recompute_attempt(p_attempt uuid)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.attempts t
  set score = coalesce((
        select sum(a.points) from public.answers a where a.attempt_id = t.id and a.points is not null
      ), 0),
      max_score = (
        select coalesce(sum(q.points), 0) from public.questions q where q.id = any (t.question_ids)
      )
  where t.id = p_attempt and t.finished_at is not null;
$$;

-- يستدعيها خادم الذكاء الاصطناعي فقط (اتصال قاعدة البيانات المباشر).
create or replace function private.apply_essay_grade(p_answer_id bigint, p_points numeric, p_feedback jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_answer public.answers;
  v_question public.questions;
  v_points numeric;
  v_xp integer;
begin
  select * into v_answer from public.answers where id = p_answer_id for update;
  if not found then
    raise exception 'answer_not_found';
  end if;
  select * into v_question from public.questions where id = v_answer.question_id;
  if v_question.type <> 'essay' then
    raise exception 'not_essay';
  end if;
  if v_answer.points is not null then
    return jsonb_build_object('already_graded', true, 'points', v_answer.points,
                              'feedback', v_answer.ai_feedback -> 'grade');
  end if;

  v_points := least(greatest(round(coalesce(p_points, 0) * 2) / 2, 0), v_question.points);
  v_xp := (v_points * 10)::integer;

  update public.answers
  set points = v_points,
      is_correct = (v_points = v_question.points),
      xp = v_xp,
      ai_feedback = ai_feedback || jsonb_build_object('grade', p_feedback)
  where id = p_answer_id;

  perform private.add_xp(v_answer.student_id, v_xp);
  perform private.recompute_attempt(v_answer.attempt_id);

  return jsonb_build_object('already_graded', false, 'points', v_points, 'max_points', v_question.points,
                            'is_correct', v_points = v_question.points, 'xp', v_xp, 'feedback', p_feedback);
end;
$$;

create or replace function private.save_coach(p_answer_id bigint, p_coach jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  update public.answers
  set ai_feedback = ai_feedback || jsonb_build_object('coach', p_coach)
  where id = p_answer_id;
$$;

create or replace function private.domain_stats(p_student uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(jsonb_agg(row_to_json(s) order by s.sort_order), '[]'::jsonb)
  from (
    select d.key, d.name_ar as name, d.subject, d.sort_order,
           count(a.id) filter (where a.is_correct is not null) as answered,
           count(a.id) filter (where a.is_correct) as correct,
           case when count(a.id) filter (where a.is_correct is not null) = 0 then null
                else round(100.0 * count(a.id) filter (where a.is_correct)
                           / count(a.id) filter (where a.is_correct is not null)) end as accuracy,
           coalesce(round(avg(a.time_ms)), 0) as avg_time_ms
    from public.profiles p
    join public.domains d on d.grade = p.grade
    left join public.questions q on q.domain = d.key
    left join public.answers a on a.question_id = q.id and a.student_id = p.id
    where p.id = p_student
    group by d.key, d.name_ar, d.subject, d.sort_order
  ) s;
$$;

-- الخطأ المتكرر: في آخر 10 إجابات من نفس المجال، 3 أخطاء أو أكثر ونسبة صواب أقل من 60٪.
create or replace function private.repeated_errors(p_student uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with ranked as (
    select q.domain, a.is_correct,
           row_number() over (partition by q.domain order by a.created_at desc) as rn
    from public.answers a
    join public.questions q on q.id = a.question_id
    where a.student_id = p_student and a.is_correct is not null
  ),
  recent as (
    select domain,
           count(*) as total,
           count(*) filter (where not is_correct) as wrong
    from ranked
    where rn <= 10
    group by domain
  )
  select coalesce(jsonb_agg(jsonb_build_object(
           'domain', r.domain,
           'name', d.name_ar,
           'subject', d.subject,
           'wrong', r.wrong,
           'total', r.total,
           'accuracy', round(100.0 * (r.total - r.wrong) / r.total),
           'tip', d.tip_ar
         ) order by r.wrong desc), '[]'::jsonb)
  from recent r
  join public.domains d on d.key = r.domain
  where r.wrong >= 3 and (r.total - r.wrong)::numeric / r.total < 0.6;
$$;

create or replace function private.challenge_list(p_student uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_today date := private.local_today();
  v_week date := private.local_week_start();
  v_day_start timestamptz := private.local_start(v_today);
  v_week_start timestamptz := private.local_start(v_week);
  v_result jsonb := '[]'::jsonb;
  v_def record;
  v_progress integer;
  v_period date;
begin
  for v_def in
    select * from (values
      ('daily_exam', 'أنهِ امتحانا اليوم', 'daily', 1, 30, 1),
      ('daily_correct', 'أجب 10 إجابات صحيحة اليوم', 'daily', 10, 40, 2),
      ('weekly_lab', 'استكشف 3 نماذج مختلفة في المختبر هذا الأسبوع', 'weekly', 3, 50, 3),
      ('weekly_fix', 'صحح 3 أخطاء من دفتر أخطائك هذا الأسبوع', 'weekly', 3, 50, 4),
      ('weekly_escape', 'اهرب من الكوكب مرة هذا الأسبوع', 'weekly', 1, 60, 5),
      ('once_perfect', 'احصل على العلامة الكاملة في امتحان', 'once', 1, 100, 6)
    ) as t(key, title, period, target, reward, sort_order)
  loop
    v_period := case v_def.period when 'daily' then v_today when 'weekly' then v_week else date '2000-01-01' end;

    v_progress := case v_def.key
      when 'daily_exam' then (
        select count(*) from public.attempts
        where student_id = p_student and subject <> 'game' and finished_at >= v_day_start)
      when 'daily_correct' then (
        select count(*) from public.answers
        where student_id = p_student and is_correct and created_at >= v_day_start)
      when 'weekly_lab' then (
        select count(distinct model_key) from public.lab_visits
        where student_id = p_student and visited_at >= v_week_start)
      when 'weekly_fix' then (
        select count(distinct question_id) from public.answers
        where student_id = p_student and corrected_at >= v_week_start)
      when 'weekly_escape' then (
        select count(*) from public.attempts
        where student_id = p_student and subject = 'game' and won and finished_at >= v_week_start)
      when 'once_perfect' then (
        select count(*) from public.attempts
        where student_id = p_student and subject <> 'game' and finished_at is not null
          and max_score > 0 and score = max_score)
    end;

    v_result := v_result || jsonb_build_object(
      'key', v_def.key,
      'title', v_def.title,
      'period', v_def.period,
      'target', v_def.target,
      'progress', least(v_progress, v_def.target),
      'reward', v_def.reward,
      'claimed', exists (
        select 1 from public.challenge_claims c
        where c.student_id = p_student and c.challenge_key = v_def.key and c.period_start = v_period),
      'period_start', v_period
    );
  end loop;
  return v_result;
end;
$$;

-- ============================================================
-- إنشاء الملف الشخصي تلقائيا عند التسجيل
-- ============================================================

create or replace function private.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
  v_name text := regexp_replace(trim(coalesce(v_meta ->> 'full_name', '')), '\s+', ' ', 'g');
  v_grade smallint;
  v_school text := nullif(trim(coalesce(v_meta ->> 'school', '')), '');
begin
  if exists (select 1 from public.teacher_emails t where t.email = lower(new.email)) then
    insert into public.profiles (id, role, full_name)
    values (new.id, 'teacher', case when length(v_name) >= 3 then v_name else 'المعلم' end);
    return new;
  end if;

  if coalesce(v_meta ->> 'grade', '') not in ('4', '8') then
    raise exception 'grade_required';
  end if;
  v_grade := (v_meta ->> 'grade')::smallint;

  if array_length(regexp_split_to_array(v_name, ' '), 1) < 3 then
    raise exception 'three_part_name_required';
  end if;
  if v_school is null then
    raise exception 'school_required';
  end if;

  insert into public.profiles (id, role, full_name, grade, school)
  values (new.id, 'student', v_name, v_grade, v_school);
  return new;
end;
$$;

do $$
begin
  if exists (select 1 from pg_roles where rolname = 'supabase_auth_admin') then
    grant usage on schema private to supabase_auth_admin;
    grant execute on function private.handle_new_user() to supabase_auth_admin;
  end if;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function private.handle_new_user();

-- ============================================================
-- سياسات الحماية (RLS)
-- ============================================================

drop policy if exists profiles_select on public.profiles;
create policy profiles_select on public.profiles
  for select to authenticated
  using (id = (select auth.uid()) or (select private.is_teacher()));

drop policy if exists domains_select on public.domains;
create policy domains_select on public.domains
  for select to authenticated
  using (true);

drop policy if exists questions_teacher_select on public.questions;
create policy questions_teacher_select on public.questions
  for select to authenticated
  using ((select private.is_teacher()));

drop policy if exists attempts_select on public.attempts;
create policy attempts_select on public.attempts
  for select to authenticated
  using (student_id = (select auth.uid()) or (select private.is_teacher()));

drop policy if exists answers_select on public.answers;
create policy answers_select on public.answers
  for select to authenticated
  using (student_id = (select auth.uid()) or (select private.is_teacher()));

drop policy if exists lab_visits_select on public.lab_visits;
create policy lab_visits_select on public.lab_visits
  for select to authenticated
  using (student_id = (select auth.uid()) or (select private.is_teacher()));

drop policy if exists challenge_claims_select on public.challenge_claims;
create policy challenge_claims_select on public.challenge_claims
  for select to authenticated
  using (student_id = (select auth.uid()));

grant usage on schema private to authenticated;
grant execute on function private.is_teacher() to authenticated;

revoke insert, update, delete on all tables in schema public from anon, authenticated;
revoke all on public.teacher_emails from anon, authenticated;
revoke all on all tables in schema public from anon;

-- ============================================================
-- دوال التطبيق (RPC)
-- ============================================================

create or replace function private.require_student()
returns public.profiles
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles;
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  select * into v_profile from public.profiles where id = auth.uid();
  if not found or v_profile.role <> 'student' then
    raise exception 'not_student';
  end if;
  return v_profile;
end;
$$;

create or replace function public.start_exam(p_subject text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
  v_ids text[];
  v_attempt uuid;
begin
  if p_subject = 'math' or p_subject = 'science' then
    v_ids := private.pick_questions(v_profile.id, v_profile.grade, p_subject, 10, 2);
  elsif p_subject = 'mixed' then
    v_ids := private.pick_questions(v_profile.id, v_profile.grade, 'math', 5, 1)
          || private.pick_questions(v_profile.id, v_profile.grade, 'science', 5, 1);
  elsif p_subject = 'game' then
    v_ids := private.pick_questions(v_profile.id, v_profile.grade, 'math', 8, 0, true)
          || private.pick_questions(v_profile.id, v_profile.grade, 'science', 8, 0, true);
    select array_agg(id order by random()) into v_ids from unnest(v_ids) as id;
  else
    raise exception 'bad_subject';
  end if;

  if coalesce(array_length(v_ids, 1), 0) = 0 then
    raise exception 'no_questions';
  end if;

  insert into public.attempts (student_id, grade, subject, question_ids)
  values (v_profile.id, v_profile.grade, p_subject, v_ids)
  returning id into v_attempt;

  return jsonb_build_object(
    'attempt_id', v_attempt,
    'subject', p_subject,
    'questions', (
      select jsonb_agg(private.question_public(q) order by array_position(v_ids, q.id))
      from public.questions q
      where q.id = any (v_ids)
    )
  );
end;
$$;

create or replace function public.submit_answer(p_attempt uuid, p_question text, p_answer text, p_time_ms integer)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
  v_attempt public.attempts;
  v_question public.questions;
  v_correct boolean;
  v_xp integer := 0;
  v_answer_id bigint;
  v_clean text := left(trim(coalesce(p_answer, '')), 2000);
begin
  select * into v_attempt from public.attempts where id = p_attempt and student_id = v_profile.id;
  if not found then
    raise exception 'attempt_not_found';
  end if;
  if v_attempt.finished_at is not null then
    raise exception 'attempt_finished';
  end if;
  if not (p_question = any (v_attempt.question_ids)) then
    raise exception 'question_not_in_attempt';
  end if;
  if v_clean = '' then
    raise exception 'empty_answer';
  end if;

  select * into v_question from public.questions where id = p_question;

  if v_question.type = 'mcq' and not private.valid_choice(v_question, v_clean) then
    raise exception 'bad_answer';
  end if;

  if v_question.type = 'essay' then
    insert into public.answers (attempt_id, student_id, question_id, answer, time_ms)
    values (p_attempt, v_profile.id, p_question, v_clean, least(greatest(coalesce(p_time_ms, 0), 0), 3600000))
    on conflict (attempt_id, question_id) do nothing
    returning id into v_answer_id;
    if v_answer_id is null then
      raise exception 'already_answered';
    end if;
    return jsonb_build_object('pending', true, 'answer_id', v_answer_id);
  end if;

  v_correct := private.answer_matches(v_question, v_clean);
  if v_correct then
    v_xp := case when v_attempt.subject = 'game' then 5 else 10 end;
  end if;

  insert into public.answers (attempt_id, student_id, question_id, answer, is_correct, points, xp, time_ms)
  values (p_attempt, v_profile.id, p_question, v_clean, v_correct,
          case when v_correct then v_question.points else 0 end, v_xp,
          least(greatest(coalesce(p_time_ms, 0), 0), 3600000))
  on conflict (attempt_id, question_id) do nothing
  returning id into v_answer_id;
  if v_answer_id is null then
    raise exception 'already_answered';
  end if;

  perform private.add_xp(v_profile.id, v_xp);

  return jsonb_build_object(
    'pending', false,
    'answer_id', v_answer_id,
    'is_correct', v_correct,
    'xp', v_xp,
    'correct_answer', v_question.answer,
    'correct_answer_text', private.correct_answer_text(v_question),
    'explanation', v_question.explanation
  );
end;
$$;

create or replace function public.finish_attempt(p_attempt uuid)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
  v_attempt public.attempts;
  v_correct_count integer;
  v_bonus integer := 0;
begin
  select * into v_attempt from public.attempts
  where id = p_attempt and student_id = v_profile.id
  for update;
  if not found then
    raise exception 'attempt_not_found';
  end if;

  if v_attempt.finished_at is null then
    select count(*) filter (where is_correct) into v_correct_count
    from public.answers where attempt_id = p_attempt;

    update public.attempts set finished_at = now() where id = p_attempt;
    perform private.recompute_attempt(p_attempt);
    select * into v_attempt from public.attempts where id = p_attempt;

    if v_attempt.subject = 'game' then
      update public.attempts set won = (v_correct_count >= 7) where id = p_attempt;
      if v_correct_count >= 7 then
        v_bonus := 40;
      end if;
    else
      v_bonus := 20;
      if v_attempt.max_score > 0 and v_attempt.score = v_attempt.max_score then
        v_bonus := v_bonus + 30;
      end if;
    end if;

    update public.attempts set bonus_xp = v_bonus where id = p_attempt;
    perform private.add_xp(v_profile.id, v_bonus);
  end if;

  return public.attempt_summary(p_attempt);
end;
$$;

create or replace function public.attempt_summary(p_attempt uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_attempt public.attempts;
  v_xp integer;
begin
  select * into v_attempt from public.attempts where id = p_attempt;
  if not found or (v_attempt.student_id <> auth.uid() and not private.is_teacher()) then
    raise exception 'attempt_not_found';
  end if;

  select coalesce(sum(xp), 0) + v_attempt.bonus_xp into v_xp
  from public.answers where attempt_id = p_attempt;

  return jsonb_build_object(
    'attempt_id', v_attempt.id,
    'subject', v_attempt.subject,
    'started_at', v_attempt.started_at,
    'finished_at', v_attempt.finished_at,
    'score', v_attempt.score,
    'max_score', v_attempt.max_score,
    'won', v_attempt.won,
    'bonus_xp', v_attempt.bonus_xp,
    'xp_earned', v_xp,
    'total_xp', (select xp from public.profiles where id = v_attempt.student_id),
    'items', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'order', o.n,
               'question_id', q.id,
               'subject', q.subject,
               'domain', q.domain,
               'domain_name', d.name_ar,
               'type', q.type,
               'prompt', q.prompt,
               'answered', a.id is not null,
               'answer_id', a.id,
               'is_correct', a.is_correct,
               'points', a.points,
               'max_points', q.points,
               'time_ms', coalesce(a.time_ms, 0)
             ) order by o.n), '[]'::jsonb)
      from unnest(v_attempt.question_ids) with ordinality as o (qid, n)
      join public.questions q on q.id = o.qid
      join public.domains d on d.key = q.domain
      left join public.answers a on a.attempt_id = v_attempt.id and a.question_id = q.id
    )
  );
end;
$$;

create or replace function public.my_dashboard()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
begin
  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'full_name', v_profile.full_name,
      'grade', v_profile.grade,
      'school', v_profile.school,
      'xp', v_profile.xp,
      'level', private.level_for(v_profile.xp)
    ),
    'exams_done', (select count(*) from public.attempts
                   where student_id = v_profile.id and subject <> 'game' and finished_at is not null),
    'games_won', (select count(*) from public.attempts
                  where student_id = v_profile.id and subject = 'game' and won),
    'domains', private.domain_stats(v_profile.id),
    'repeated_errors', private.repeated_errors(v_profile.id),
    'challenges', private.challenge_list(v_profile.id),
    'open_mistakes', (select count(distinct question_id) from public.answers
                      where student_id = v_profile.id and is_correct = false and corrected_at is null),
    'recent_attempts', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', t.id, 'subject', t.subject, 'score', t.score, 'max_score', t.max_score,
               'finished_at', t.finished_at, 'won', t.won) order by t.finished_at desc), '[]'::jsonb)
      from (select * from public.attempts
            where student_id = v_profile.id and finished_at is not null
            order by finished_at desc limit 8) t
    )
  );
end;
$$;

create or replace function public.my_mistakes()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
begin
  return (
    select coalesce(jsonb_agg(item order by item ->> 'created_at' desc), '[]'::jsonb)
    from (
      select distinct on (a.question_id)
        jsonb_build_object(
          'answer_id', a.id,
          'question', private.question_public(q),
          'given', a.answer,
          'given_text', case when q.type = 'mcq' then q.choices ->> (a.answer::integer) else a.answer end,
          'correct_answer_text', private.correct_answer_text(q),
          'explanation', q.explanation,
          'points', a.points,
          'ai_feedback', a.ai_feedback,
          'created_at', a.created_at,
          'times_wrong', count(*) over (partition by a.question_id)
        ) as item
      from public.answers a
      join public.questions q on q.id = a.question_id
      where a.student_id = v_profile.id and a.is_correct = false and a.corrected_at is null
      order by a.question_id, a.created_at desc
    ) m
  );
end;
$$;

create or replace function public.retry_mistake(p_question text, p_answer text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
  v_question public.questions;
  v_correct boolean;
begin
  select * into v_question from public.questions where id = p_question;
  if not found or not exists (
    select 1 from public.answers
    where student_id = v_profile.id and question_id = p_question
      and is_correct = false and corrected_at is null
  ) then
    raise exception 'mistake_not_found';
  end if;
  if v_question.type = 'essay' then
    raise exception 'essay_not_retryable';
  end if;

  if v_question.type = 'mcq' and not private.valid_choice(v_question, trim(p_answer)) then
    raise exception 'bad_answer';
  end if;

  v_correct := private.answer_matches(v_question, p_answer);
  if v_correct then
    update public.answers set corrected_at = now()
    where student_id = v_profile.id and question_id = p_question
      and is_correct = false and corrected_at is null;
    perform private.add_xp(v_profile.id, 5);
  end if;

  return jsonb_build_object(
    'is_correct', v_correct,
    'xp', case when v_correct then 5 else 0 end,
    'correct_answer', case when v_correct then v_question.answer end,
    'correct_answer_text', case when v_correct then private.correct_answer_text(v_question) end,
    'explanation', case when v_correct then v_question.explanation end
  );
end;
$$;

-- دفتر الأخطاء: المقالي يغلق يدويا بعد قراءة الملاحظات.
create or replace function public.dismiss_essay_mistake(p_question text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
begin
  update public.answers a set corrected_at = now()
  from public.questions q
  where q.id = a.question_id and q.type = 'essay'
    and a.student_id = v_profile.id and a.question_id = p_question
    and a.is_correct = false and a.corrected_at is null;
end;
$$;

create or replace function public.record_lab_visit(p_model text)
returns void
language plpgsql
volatile
security definer
set search_path = ''
as $$
begin
  if auth.uid() is null then
    raise exception 'not_authenticated';
  end if;
  if p_model not in ('plant_cell', 'animal_cell', 'respiratory', 'solar_system', 'volcano', 'circuit') then
    raise exception 'bad_model';
  end if;
  if exists (select 1 from public.profiles where id = auth.uid() and role = 'student') then
    insert into public.lab_visits (student_id, model_key) values (auth.uid(), p_model);
  end if;
end;
$$;

create or replace function public.claim_challenge(p_key text)
returns jsonb
language plpgsql
volatile
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles := private.require_student();
  v_item jsonb;
begin
  select e.value into v_item
  from jsonb_array_elements(private.challenge_list(v_profile.id)) as e
  where e.value ->> 'key' = p_key;

  if v_item is null then
    raise exception 'challenge_not_found';
  end if;
  if (v_item ->> 'claimed')::boolean then
    raise exception 'challenge_already_claimed';
  end if;
  if (v_item ->> 'progress')::integer < (v_item ->> 'target')::integer then
    raise exception 'challenge_not_complete';
  end if;

  insert into public.challenge_claims (student_id, challenge_key, period_start, xp)
  values (v_profile.id, p_key, (v_item ->> 'period_start')::date, (v_item ->> 'reward')::integer);
  perform private.add_xp(v_profile.id, (v_item ->> 'reward')::integer);

  return jsonb_build_object('xp', (v_item ->> 'reward')::integer,
                            'total_xp', (select xp from public.profiles where id = v_profile.id));
end;
$$;

create or replace function public.my_role()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select jsonb_build_object('role', p.role, 'full_name', p.full_name, 'grade', p.grade)
     from public.profiles p where p.id = auth.uid()),
    jsonb_build_object('role', null)
  );
$$;

create or replace function public.teacher_overview()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not private.is_teacher() then
    raise exception 'not_teacher';
  end if;

  return jsonb_build_object(
    'students', (
      select coalesce(jsonb_agg(s order by s ->> 'full_name'), '[]'::jsonb)
      from (
        select jsonb_build_object(
          'id', p.id,
          'full_name', p.full_name,
          'grade', p.grade,
          'school', p.school,
          'xp', p.xp,
          'level', private.level_for(p.xp),
          'exams_done', (select count(*) from public.attempts t
                         where t.student_id = p.id and t.subject <> 'game' and t.finished_at is not null),
          'avg_percent', (select round(avg(100.0 * t.score / nullif(t.max_score, 0)))
                          from public.attempts t
                          where t.student_id = p.id and t.subject <> 'game' and t.finished_at is not null),
          'last_active', (select max(a.created_at) from public.answers a where a.student_id = p.id),
          'weakest_domain', (
            select jsonb_build_object('key', d ->> 'key', 'name', d ->> 'name', 'accuracy', (d ->> 'accuracy')::integer)
            from jsonb_array_elements(private.domain_stats(p.id)) d
            where (d ->> 'answered')::integer >= 3
            order by (d ->> 'accuracy')::integer, (d ->> 'answered')::integer desc
            limit 1
          ),
          'repeated_errors', private.repeated_errors(p.id)
        ) as s
        from public.profiles p
        where p.role = 'student'
      ) x
    ),
    'common_mistakes', (
      select coalesce(jsonb_agg(m order by (m ->> 'wrong')::integer desc, m ->> 'question_id'), '[]'::jsonb)
      from (
        select jsonb_build_object(
          'question_id', q.id,
          'grade', q.grade,
          'subject', q.subject,
          'domain_name', d.name_ar,
          'prompt', q.prompt,
          'type', q.type,
          'wrong', count(*) filter (where a.is_correct = false),
          'total', count(*) filter (where a.is_correct is not null),
          'correct_answer_text', private.correct_answer_text(q),
          'top_wrong_answer', (
            select case when q.type = 'mcq' then q.choices ->> (w.answer::integer) else w.answer end
            from public.answers w
            where w.question_id = q.id and w.is_correct = false and q.type <> 'essay'
            group by w.answer
            order by count(*) desc, w.answer
            limit 1
          )
        ) as m
        from public.questions q
        join public.domains d on d.key = q.domain
        join public.answers a on a.question_id = q.id
        group by q.id, d.name_ar
        having count(*) filter (where a.is_correct = false) > 0
        order by count(*) filter (where a.is_correct = false) desc, q.id
        limit 12
      ) y
    ),
    'domains', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'key', d.key, 'name', d.name_ar, 'grade', d.grade, 'subject', d.subject,
               'answered', st.answered, 'accuracy', st.accuracy, 'avg_time_ms', st.avg_time_ms
             ) order by d.grade, d.sort_order), '[]'::jsonb)
      from public.domains d
      cross join lateral (
        select count(a.id) filter (where a.is_correct is not null) as answered,
               case when count(a.id) filter (where a.is_correct is not null) = 0 then null
                    else round(100.0 * count(a.id) filter (where a.is_correct)
                               / count(a.id) filter (where a.is_correct is not null)) end as accuracy,
               coalesce(round(avg(a.time_ms)), 0) as avg_time_ms
        from public.questions q
        join public.answers a on a.question_id = q.id
        join public.profiles p on p.id = a.student_id and p.role = 'student'
        where q.domain = d.key
      ) st
    )
  );
end;
$$;

create or replace function public.teacher_student(p_student uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_profile public.profiles;
begin
  if not private.is_teacher() then
    raise exception 'not_teacher';
  end if;
  select * into v_profile from public.profiles where id = p_student and role = 'student';
  if not found then
    raise exception 'student_not_found';
  end if;

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id, 'full_name', v_profile.full_name, 'grade', v_profile.grade,
      'school', v_profile.school, 'xp', v_profile.xp, 'level', private.level_for(v_profile.xp)),
    'domains', private.domain_stats(v_profile.id),
    'repeated_errors', private.repeated_errors(v_profile.id),
    'attempts', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'id', t.id, 'subject', t.subject, 'score', t.score, 'max_score', t.max_score,
               'finished_at', t.finished_at, 'won', t.won) order by t.finished_at desc), '[]'::jsonb)
      from public.attempts t
      where t.student_id = v_profile.id and t.finished_at is not null
    ),
    'mistakes', (
      select coalesce(jsonb_agg(jsonb_build_object(
               'question_id', q.id, 'prompt', q.prompt, 'domain_name', d.name_ar, 'type', q.type,
               'given_text', case when q.type = 'mcq' then q.choices ->> (a.answer::integer) else a.answer end,
               'correct_answer_text', private.correct_answer_text(q),
               'corrected', a.corrected_at is not null,
               'created_at', a.created_at) order by a.created_at desc), '[]'::jsonb)
      from public.answers a
      join public.questions q on q.id = a.question_id
      join public.domains d on d.key = q.domain
      where a.student_id = v_profile.id and a.is_correct = false
    )
  );
end;
$$;

-- صلاحيات الدوال: المسجلون فقط.
revoke execute on all functions in schema public from public, anon;
revoke execute on all functions in schema private from public, anon, authenticated;
grant execute on function private.is_teacher() to authenticated;
grant execute on function
  public.start_exam(text),
  public.submit_answer(uuid, text, text, integer),
  public.finish_attempt(uuid),
  public.attempt_summary(uuid),
  public.my_dashboard(),
  public.my_mistakes(),
  public.retry_mistake(text, text),
  public.dismiss_essay_mistake(text),
  public.record_lab_visit(text),
  public.claim_challenge(text),
  public.my_role(),
  public.teacher_overview(),
  public.teacher_student(uuid)
to authenticated;

-- حساب المعلم.
insert into public.teacher_emails (email) values ('thesat.org@gmail.com')
on conflict (email) do nothing;
