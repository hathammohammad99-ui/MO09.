-- رحلة تيمز: تحديث صغير لدالة ملخص الامتحان (يضيف رقم الإجابة لتصحيح المقالي لاحقا).
-- شغله مرة واحدة في SQL Editor بعد 01 و02 و03. آمن إعادة تشغيله.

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
