-- Allow active Nemawashi employees to review only their own legacy/pending submissions.
-- Editorial-role members retain access to the full review queue.
create or replace function public.academy_review_queue(p_reviewer_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_is_employee boolean := false;
  v_is_editor boolean := false;
  v_result jsonb;
begin
  select exists(select 1 from public.employees e where e.user_id=p_reviewer_id and e.active=true)
    into v_is_employee;
  select exists(select 1 from academy.member_roles where user_id=p_reviewer_id
    and role in ('reviewer','editor','senior_editor','administrator'))
    into v_is_editor;
  if not v_is_editor and not v_is_employee then raise exception 'editorial_access_required'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
    'resourceId',r.id,'versionId',v.id,'referenceCode',r.reference_code,
    'resourceType',r.resource_type,'language',v.language,'title',v.title,
    'summary',v.summary,'bodyMarkdown',v.body_markdown,
    'submittedAt',v.submitted_at,'authorId',v.submitted_by,
    'authorName',coalesce(nullif(p.display_name,''),p.username,'Academy contributor'),
    'authorVerified',exists(select 1 from public.employees e where e.user_id=v.submitted_by and e.active=true)
  ) order by v.submitted_at asc),'[]'::jsonb)
  into v_result
  from academy.resource_versions v
  join academy.resources r on r.id=v.resource_id
  left join public.profiles p on p.id=v.submitted_by
  where v.status='under_review'
    and (v_is_editor or (v_is_employee and r.created_by=p_reviewer_id and v.submitted_by=p_reviewer_id));
  return v_result;
end;
$function$;

create or replace function public.academy_review_submission(
  p_reviewer_id uuid, p_version_id uuid, p_decision text, p_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $function$
declare
  v_resource_id uuid;
  v_is_employee boolean := false;
  v_is_editor boolean := false;
  v_is_own_submission boolean := false;
begin
  select exists(select 1 from public.employees e where e.user_id=p_reviewer_id and e.active=true)
    into v_is_employee;
  select exists(select 1 from academy.member_roles where user_id=p_reviewer_id
    and role in ('reviewer','editor','senior_editor','administrator'))
    into v_is_editor;
  select v.resource_id into v_resource_id
  from academy.resource_versions v join academy.resources r on r.id=v.resource_id
  where v.id=p_version_id and v.status='under_review'
    and v.submitted_by=p_reviewer_id and r.created_by=p_reviewer_id;
  v_is_own_submission := v_resource_id is not null;
  if not v_is_editor and not (v_is_employee and v_is_own_submission) then
    raise exception 'editorial_access_required';
  end if;
  if p_decision not in ('publish','reject') then raise exception 'invalid_decision'; end if;

  select resource_id into v_resource_id from academy.resource_versions
  where id=p_version_id and status='under_review' for update;
  if v_resource_id is null then raise exception 'submission_not_found'; end if;

  if p_decision='publish' then
    update academy.resource_versions old set status='archived'
    where old.resource_id=v_resource_id
      and old.language=(select language from academy.resource_versions where id=p_version_id)
      and old.status='published';
    update academy.resource_versions
    set status='published',reviewed_by=p_reviewer_id,review_note=null,published_at=now()
    where id=p_version_id;
  else
    update academy.resource_versions
    set status='rejected',reviewed_by=p_reviewer_id,review_note=left(coalesce(p_note,''),2000)
    where id=p_version_id;
  end if;
  update academy.resources set updated_at=now() where id=v_resource_id;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id,details)
  values(p_reviewer_id,case when p_decision='publish' then 'submission_published' else 'submission_rejected' end,
    v_resource_id,p_version_id,jsonb_build_object('decision',p_decision,'note',left(coalesce(p_note,''),2000)));
  return jsonb_build_object('versionId',p_version_id,'status',case when p_decision='publish' then 'published' else 'rejected' end);
end;
$function$;

revoke all on function public.academy_review_queue(uuid) from public, anon, authenticated;
grant execute on function public.academy_review_queue(uuid) to service_role;
revoke all on function public.academy_review_submission(uuid,uuid,text,text) from public, anon, authenticated;
grant execute on function public.academy_review_submission(uuid,uuid,text,text) to service_role;
