-- Serialize revision numbering per resource and preserve the full numeric suffix
-- once a reference counter grows beyond six digits.

create or replace function public.academy_create_page(
  p_user_id uuid,p_resource_type text,p_language text,p_title text,p_summary text,p_body_markdown text
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_prefix text; v_number bigint; v_reference text; v_resource_id uuid; v_version_id uuid;
begin
  if p_user_id is null then raise exception 'authentication_required'; end if;
  if p_title is null or char_length(trim(p_title)) not between 3 and 200 then raise exception 'invalid_title'; end if;
  if p_body_markdown is null or char_length(trim(p_body_markdown)) not between 20 and 100000 then raise exception 'invalid_content'; end if;
  if p_language is null or p_language !~ '^[a-z]{2,3}(-[A-Za-z0-9]{2,8})*$' then raise exception 'invalid_language'; end if;
  v_prefix:=case p_resource_type
    when 'article' then 'ART' when 'research' then 'RES' when 'archive' then 'ARC'
    when 'dataset' then 'DAT' when 'person' then 'PER' when 'organization' then 'ORG'
    when 'collection' then 'COL' when 'media' then 'MED' when 'document' then 'DOC' else null end;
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

create or replace function public.academy_suggest_revision(
  p_user_id uuid,p_resource_id uuid,p_language text,p_title text,p_summary text,p_body_markdown text
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_version integer; v_version_id uuid;
begin
  if p_user_id is null then raise exception 'authentication_required'; end if;
  perform 1 from academy.resources where id=p_resource_id for update;
  if not exists(
    select 1 from academy.resources r join academy.resource_versions v on v.resource_id=r.id
    where r.id=p_resource_id and v.language=p_language and v.status='published'
  ) then raise exception 'published_resource_not_found'; end if;
  if p_title is null or char_length(trim(p_title)) not between 3 and 200 then raise exception 'invalid_title'; end if;
  if p_body_markdown is null or char_length(trim(p_body_markdown)) not between 20 and 100000 then raise exception 'invalid_content'; end if;
  select coalesce(max(version_number),0)+1 into v_version
  from academy.resource_versions where resource_id=p_resource_id and language=p_language;
  insert into academy.resource_versions(resource_id,language,version_number,title,summary,body_markdown,status,submitted_by,submitted_at)
  values(p_resource_id,p_language,v_version,trim(p_title),coalesce(p_summary,''),p_body_markdown,'under_review',p_user_id,now())
  returning id into v_version_id;
  insert into academy.activity_log(actor_id,event_type,resource_id,version_id)
  values(p_user_id,'revision_suggested',p_resource_id,v_version_id);
  return jsonb_build_object('versionId',v_version_id,'status','under_review');
end; $$;
