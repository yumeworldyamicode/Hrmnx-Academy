-- Apply the verified employee direct-publication rule to suggested revisions too.
create or replace function public.academy_suggest_revision(
 p_user_id uuid,p_resource_id uuid,p_language text,p_title text,p_summary text,p_body_markdown text
) returns jsonb language plpgsql security definer set search_path='' as $$
declare v_version integer; v_version_id uuid; v_employee boolean := false; v_status text;
begin
 if p_user_id is null then raise exception 'authentication_required'; end if;
 perform 1 from academy.resources where id=p_resource_id for update;
 if not exists(
   select 1 from academy.resources r join academy.resource_versions v on v.resource_id=r.id
   where r.id=p_resource_id and v.language=p_language and v.status='published'
 ) then raise exception 'published_resource_not_found'; end if;
 if p_title is null or char_length(trim(p_title)) not between 3 and 200 then raise exception 'invalid_title'; end if;
 if p_body_markdown is null or char_length(trim(p_body_markdown)) not between 20 and 100000 then raise exception 'invalid_content'; end if;
 select exists(select 1 from public.employees e where e.user_id=p_user_id and e.active=true) into v_employee;
 v_status:=case when v_employee then 'published' else 'under_review' end;
 select coalesce(max(version_number),0)+1 into v_version
 from academy.resource_versions where resource_id=p_resource_id and language=p_language;
 if v_employee then
   update academy.resource_versions set status='archived'
   where resource_id=p_resource_id and language=p_language and status='published';
 end if;
 insert into academy.resource_versions(resource_id,language,version_number,title,summary,body_markdown,status,submitted_by,submitted_at,published_at)
 values(p_resource_id,p_language,v_version,trim(p_title),coalesce(p_summary,''),p_body_markdown,v_status,p_user_id,now(),case when v_employee then now() else null end)
 returning id into v_version_id;
 update academy.resources set updated_at=now() where id=p_resource_id;
 insert into academy.activity_log(actor_id,event_type,resource_id,version_id,details)
 values(p_user_id,case when v_employee then 'employee_revision_published' else 'revision_suggested' end,p_resource_id,v_version_id,jsonb_build_object('status',v_status,'employeeVerified',v_employee));
 return jsonb_build_object('versionId',v_version_id,'status',v_status,'employeePublished',v_employee);
end; $$;
revoke all on function public.academy_suggest_revision(uuid,uuid,text,text,text,text) from public,anon,authenticated;
grant execute on function public.academy_suggest_revision(uuid,uuid,text,text,text,text) to service_role;
