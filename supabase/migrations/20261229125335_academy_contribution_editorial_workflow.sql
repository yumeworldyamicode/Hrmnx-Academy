-- Hrmnx Academy contribution and editorial workflow.
-- Internal records stay in the private academy schema. Only narrowly scoped
-- published-read functions are available to public API roles.

grant usage on schema academy to service_role;

create table academy.resource_counters (
  prefix text primary key,
  next_value bigint not null check (next_value > 0)
);
insert into academy.resource_counters(prefix,next_value) values
  ('ART',1),('RES',1),('ARC',1),('DAT',1),('PER',1),('ORG',1),('COL',1),('MED',1),('DOC',1)
on conflict (prefix) do nothing;

create table academy.resources (
  id uuid primary key default gen_random_uuid(),
  reference_code text not null unique,
  resource_type text not null check (resource_type in
    ('article','research','archive','dataset','person','organization','collection','media','document')),
  created_by uuid not null references auth.users(id) on delete restrict,
  is_official_record boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table academy.resource_versions (
  id uuid primary key default gen_random_uuid(),
  resource_id uuid not null references academy.resources(id) on delete cascade,
  language text not null check (language ~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$'),
  version_number integer not null check (version_number > 0),
  title text not null check (char_length(title) between 3 and 200),
  summary text not null default '' check (char_length(summary) <= 600),
  body_markdown text not null check (char_length(body_markdown) between 20 and 100000),
  status text not null default 'draft' check (status in ('draft','under_review','published','rejected','archived')),
  submitted_by uuid not null references auth.users(id) on delete restrict,
  reviewed_by uuid references auth.users(id) on delete set null,
  review_note text,
  created_at timestamptz not null default now(),
  submitted_at timestamptz,
  published_at timestamptz,
  unique(resource_id,language,version_number)
);
create index academy_versions_public_lookup on academy.resource_versions(resource_id,language,version_number desc) where status='published';
create index academy_versions_review_queue on academy.resource_versions(submitted_at desc) where status='under_review';
create index academy_versions_author on academy.resource_versions(submitted_by,created_at desc);

create table academy.member_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('reviewer','editor','senior_editor','administrator')),
  granted_by uuid references auth.users(id) on delete set null,
  created_at timestamptz not null default now(),
  primary key(user_id,role)
);
create table academy.activity_log (
  id bigint generated always as identity primary key,
  actor_id uuid references auth.users(id) on delete set null,
  event_type text not null,
  resource_id uuid references academy.resources(id) on delete set null,
  version_id uuid references academy.resource_versions(id) on delete set null,
  details jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

alter table academy.resource_counters enable row level security;
alter table academy.resources enable row level security;
alter table academy.resource_versions enable row level security;
alter table academy.member_roles enable row level security;
alter table academy.activity_log enable row level security;
grant all on all tables in schema academy to service_role;
grant all on all sequences in schema academy to service_role;
alter default privileges for role postgres in schema academy grant all on tables to service_role;
alter default privileges for role postgres in schema academy grant all on sequences to service_role;

create or replace function public.academy_create_page(p_user_id uuid,p_resource_type text,p_language text,p_title text,p_summary text,p_body_markdown text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_prefix text; v_number bigint; v_reference text; v_resource_id uuid; v_version_id uuid;
begin
  if p_user_id is null then raise exception 'authentication_required'; end if;
  if p_title is null or char_length(trim(p_title)) not between 3 and 200 then raise exception 'invalid_title'; end if;
  if p_body_markdown is null or char_length(trim(p_body_markdown)) not between 20 and 100000 then raise exception 'invalid_content'; end if;
  if p_language is null or p_language !~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$' then raise exception 'invalid_language'; end if;
  v_prefix:=case p_resource_type when 'article' then 'ART' when 'research' then 'RES' when 'archive' then 'ARC' when 'dataset' then 'DAT' when 'person' then 'PER' when 'organization' then 'ORG' when 'collection' then 'COL' when 'media' then 'MED' when 'document' then 'DOC' else null end;
  if v_prefix is null then raise exception 'invalid_resource_type'; end if;
  insert into academy.resource_counters(prefix,next_value) values(v_prefix,2)
  on conflict(prefix) do update set next_value=academy.resource_counters.next_value+1
  returning next_value-1 into v_number;
  v_reference:='HRA-'||v_prefix||'-'||case when length(v_number::text)<6 then lpad(v_number::text,6,'0') else v_number::text end;
  insert into academy.resources(reference_code,resource_type,created_by) values(v_reference,p_resource_type,p_user_id) returning id into v_resource_id;
  insert into academy.resource_versions(resource_id,language,version_number,title,summary,body_markdown,status,submitted_by)
  values(v_resource_id,p_language,1,trim(p_title),coalesce(p_summary,''),p_body_markdown,'draft',p_user_id) returning id into v_version_id;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id) values(p_user_id,'page_created',v_resource_id,v_version_id);
  return jsonb_build_object('resourceId',v_resource_id,'versionId',v_version_id,'referenceCode',v_reference,'status','draft');
end; $$;

create or replace function public.academy_save_draft(p_user_id uuid,p_version_id uuid,p_title text,p_summary text,p_body_markdown text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_resource_id uuid;
begin
  if p_user_id is null then raise exception 'authentication_required'; end if;
  if p_title is null or char_length(trim(p_title)) not between 3 and 200 then raise exception 'invalid_title'; end if;
  if p_body_markdown is null or char_length(trim(p_body_markdown)) not between 20 and 100000 then raise exception 'invalid_content'; end if;
  update academy.resource_versions v set title=trim(p_title),summary=coalesce(p_summary,''),body_markdown=p_body_markdown,status='draft',submitted_at=null,review_note=null
  from academy.resources r where v.id=p_version_id and v.resource_id=r.id and r.created_by=p_user_id and v.submitted_by=p_user_id and v.status in ('draft','rejected')
  returning v.resource_id into v_resource_id;
  if v_resource_id is null then raise exception 'draft_not_found_or_not_editable'; end if;
  update academy.resources set updated_at=now() where id=v_resource_id;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id) values(p_user_id,'draft_saved',v_resource_id,p_version_id);
  return jsonb_build_object('versionId',p_version_id,'status','draft');
end; $$;

create or replace function public.academy_submit_draft(p_user_id uuid,p_version_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_resource_id uuid;
begin
  update academy.resource_versions v set status='under_review',submitted_at=now(),review_note=null
  from academy.resources r where v.id=p_version_id and v.resource_id=r.id and r.created_by=p_user_id and v.submitted_by=p_user_id and v.status='draft'
  returning v.resource_id into v_resource_id;
  if v_resource_id is null then raise exception 'draft_not_found_or_not_submittable'; end if;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id) values(p_user_id,'page_submitted',v_resource_id,p_version_id);
  return jsonb_build_object('versionId',p_version_id,'status','under_review');
end; $$;

create or replace function public.academy_suggest_revision(p_user_id uuid,p_resource_id uuid,p_language text,p_title text,p_summary text,p_body_markdown text)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_version integer; v_version_id uuid;
begin
  if p_user_id is null then raise exception 'authentication_required'; end if;
  if not exists(select 1 from academy.resources r join academy.resource_versions v on v.resource_id=r.id where r.id=p_resource_id and v.language=p_language and v.status='published') then raise exception 'published_resource_not_found'; end if;
  if p_title is null or char_length(trim(p_title)) not between 3 and 200 then raise exception 'invalid_title'; end if;
  if p_body_markdown is null or char_length(trim(p_body_markdown)) not between 20 and 100000 then raise exception 'invalid_content'; end if;
  perform 1 from academy.resources where id=p_resource_id for update;
  select coalesce(max(version_number),0)+1 into v_version from academy.resource_versions where resource_id=p_resource_id and language=p_language;
  insert into academy.resource_versions(resource_id,language,version_number,title,summary,body_markdown,status,submitted_by,submitted_at)
  values(p_resource_id,p_language,v_version,trim(p_title),coalesce(p_summary,''),p_body_markdown,'under_review',p_user_id,now()) returning id into v_version_id;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id) values(p_user_id,'revision_suggested',p_resource_id,v_version_id);
  return jsonb_build_object('versionId',v_version_id,'status','under_review');
end; $$;

create or replace function public.academy_my_contributions(p_user_id uuid)
returns jsonb language sql security definer set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object('resourceId',r.id,'versionId',v.id,'referenceCode',r.reference_code,'resourceType',r.resource_type,'language',v.language,'title',v.title,'status',v.status,'createdAt',v.created_at,'submittedAt',v.submitted_at,'reviewNote',v.review_note) order by v.created_at desc),'[]'::jsonb)
  from academy.resource_versions v join academy.resources r on r.id=v.resource_id where v.submitted_by=p_user_id;
$$;

create or replace function public.academy_review_queue(p_reviewer_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_result jsonb;
begin
  if not exists(select 1 from academy.member_roles where user_id=p_reviewer_id and role in ('reviewer','editor','senior_editor','administrator')) then raise exception 'editorial_access_required'; end if;
  select coalesce(jsonb_agg(jsonb_build_object('resourceId',r.id,'versionId',v.id,'referenceCode',r.reference_code,'resourceType',r.resource_type,'language',v.language,'title',v.title,'summary',v.summary,'bodyMarkdown',v.body_markdown,'submittedAt',v.submitted_at,'authorId',v.submitted_by,'authorName',coalesce(nullif(p.display_name,''),p.username,'Academy contributor'),'authorVerified',exists(select 1 from public.employees e where e.user_id=v.submitted_by and e.active=true)) order by v.submitted_at asc),'[]'::jsonb)
  into v_result from academy.resource_versions v join academy.resources r on r.id=v.resource_id left join public.profiles p on p.id=v.submitted_by where v.status='under_review';
  return v_result;
end; $$;

create or replace function public.academy_review_submission(p_reviewer_id uuid,p_version_id uuid,p_decision text,p_note text default null)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_resource_id uuid;
begin
  if not exists(select 1 from academy.member_roles where user_id=p_reviewer_id and role in ('reviewer','editor','senior_editor','administrator')) then raise exception 'editorial_access_required'; end if;
  if p_decision not in ('publish','reject') then raise exception 'invalid_decision'; end if;
  select resource_id into v_resource_id from academy.resource_versions where id=p_version_id and status='under_review' for update;
  if v_resource_id is null then raise exception 'submission_not_found'; end if;
  if p_decision='publish' then
    update academy.resource_versions old set status='archived' where old.resource_id=v_resource_id and old.language=(select language from academy.resource_versions where id=p_version_id) and old.status='published';
    update academy.resource_versions set status='published',reviewed_by=p_reviewer_id,review_note=null,published_at=now() where id=p_version_id;
  else
    update academy.resource_versions set status='rejected',reviewed_by=p_reviewer_id,review_note=left(coalesce(p_note,''),2000) where id=p_version_id;
  end if;
  update academy.resources set updated_at=now() where id=v_resource_id;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id,details)
  values(p_reviewer_id,case when p_decision='publish' then 'submission_published' else 'submission_rejected' end,v_resource_id,p_version_id,jsonb_build_object('decision',p_decision,'note',left(coalesce(p_note,''),2000)));
  return jsonb_build_object('versionId',p_version_id,'status',case when p_decision='publish' then 'published' else 'rejected' end);
end; $$;

create or replace function public.academy_public_list(p_type text default null,p_query text default null,p_language text default null,p_limit integer default 50)
returns jsonb language sql security definer set search_path='' as $$
  select coalesce(jsonb_agg(jsonb_build_object('resourceId',x.resource_id,'referenceCode',x.reference_code,'resourceType',x.resource_type,'language',x.language,'title',x.title,'summary',x.summary,'authorName',coalesce(nullif(x.display_name,''),x.username,'Academy contributor'),'authorVerified',x.author_verified,'publishedAt',x.published_at) order by x.published_at desc),'[]'::jsonb)
  from (
    select distinct on (r.id,v.language) r.id as resource_id,r.reference_code,r.resource_type,v.language,v.title,v.summary,p.display_name,p.username,v.published_at,
      exists(select 1 from public.employees e where e.user_id=v.submitted_by and e.active=true) as author_verified
    from academy.resources r join academy.resource_versions v on v.resource_id=r.id left join public.profiles p on p.id=v.submitted_by
    where v.status='published' and (p_type is null or r.resource_type=p_type) and (p_language is null or v.language=p_language)
      and (p_query is null or trim(p_query)='' or v.title ilike '%'||p_query||'%' or v.summary ilike '%'||p_query||'%')
    order by r.id,v.language,v.version_number desc limit greatest(1,least(coalesce(p_limit,50),100))
  ) x;
$$;

create or replace function public.academy_public_resource(p_reference_code text,p_language text default 'en')
returns jsonb language sql security definer set search_path='' as $$
  select jsonb_build_object('resourceId',r.id,'referenceCode',r.reference_code,'resourceType',r.resource_type,'language',v.language,'title',v.title,'summary',v.summary,'bodyMarkdown',v.body_markdown,'versionNumber',v.version_number,'publishedAt',v.published_at,'authorName',coalesce(nullif(p.display_name,''),p.username,'Academy contributor'),'authorVerified',exists(select 1 from public.employees e where e.user_id=v.submitted_by and e.active=true))
  from academy.resources r join academy.resource_versions v on v.resource_id=r.id left join public.profiles p on p.id=v.submitted_by
  where r.reference_code=p_reference_code and v.language=p_language and v.status='published' order by v.version_number desc limit 1;
$$;

revoke all on function public.academy_create_page(uuid,text,text,text,text,text) from public,anon,authenticated;
revoke all on function public.academy_save_draft(uuid,uuid,text,text,text) from public,anon,authenticated;
revoke all on function public.academy_submit_draft(uuid,uuid) from public,anon,authenticated;
revoke all on function public.academy_suggest_revision(uuid,uuid,text,text,text,text) from public,anon,authenticated;
revoke all on function public.academy_my_contributions(uuid) from public,anon,authenticated;
revoke all on function public.academy_review_queue(uuid) from public,anon,authenticated;
revoke all on function public.academy_review_submission(uuid,uuid,text,text) from public,anon,authenticated;
grant execute on function public.academy_create_page(uuid,text,text,text,text,text) to service_role;
grant execute on function public.academy_save_draft(uuid,uuid,text,text,text) to service_role;
grant execute on function public.academy_submit_draft(uuid,uuid) to service_role;
grant execute on function public.academy_suggest_revision(uuid,uuid,text,text,text,text) to service_role;
grant execute on function public.academy_my_contributions(uuid) to service_role;
grant execute on function public.academy_review_queue(uuid) to service_role;
grant execute on function public.academy_review_submission(uuid,uuid,text,text) to service_role;
revoke all on function public.academy_public_list(text,text,text,integer) from public;
revoke all on function public.academy_public_resource(text,text) from public;
grant execute on function public.academy_public_list(text,text,text,integer) to anon,authenticated,service_role;
grant execute on function public.academy_public_resource(text,text) to anon,authenticated,service_role;
