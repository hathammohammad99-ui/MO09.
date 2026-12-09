-- رحلة تيمز: دوال خاصة بخادم الذكاء الاصطناعي (Edge Function). لا يستدعيها التطبيق مباشرة.
-- شغل هذا الملف في SQL Editor بعد 01 و02.

create or replace function public.ai_get_answer(p_answer_id bigint)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'answer_id', a.id,
    'student_id', a.student_id,
    'answer', a.answer,
    'is_correct', a.is_correct,
    'points', a.points,
    'ai_feedback', a.ai_feedback,
    'given_text', case when q.type = 'mcq' and a.answer ~ '^[0-9]$' then q.choices ->> (a.answer::integer) else a.answer end,
    'correct_text', private.correct_answer_text(q),
    'grade', q.grade,
    'domain_name', d.name_ar,
    'q', jsonb_build_object(
      'id', q.id, 'type', q.type, 'prompt', q.prompt, 'rubric', q.rubric, 'model_answer', q.answer,
      'explanation', q.explanation, 'points', q.points, 'unit', q.unit)
  )
  from public.answers a
  join public.questions q on q.id = a.question_id
  join public.domains d on d.key = q.domain
  where a.id = p_answer_id;
$$;

create or replace function public.ai_apply_grade(p_answer_id bigint, p_points numeric, p_feedback jsonb)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select private.apply_essay_grade(p_answer_id, p_points, p_feedback);
$$;

create or replace function public.ai_save_coach(p_answer_id bigint, p_coach jsonb)
returns void
language sql
security definer
set search_path = ''
as $$
  select private.save_coach(p_answer_id, p_coach);
$$;

revoke execute on function public.ai_get_answer(bigint), public.ai_apply_grade(bigint, numeric, jsonb),
  public.ai_save_coach(bigint, jsonb) from public, anon, authenticated;
grant execute on function public.ai_get_answer(bigint), public.ai_apply_grade(bigint, numeric, jsonb),
  public.ai_save_coach(bigint, jsonb) to service_role;
