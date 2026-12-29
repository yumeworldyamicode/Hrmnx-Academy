-- Verified active Hrmnx employees publish their own submissions immediately.
-- Other contributors continue through the editorial review queue.
create or replace function public.academy_submit_draft(p_user_id uuid,p_version_id uuid)
returns jsonb language plpgsql security definer set search_path='' as $$
declare v_resource_id uuid; v_employee boolean := false; v_status text;
begin
 if p_user_id is null then raise exception 'authentication_required'; end if;
 select exists(select 1 from public.employees e where e.user_id=p_user_id and e.active=true) into v_employee;
 update academy.resource_versions v
 set status=case when v_employee then 'published' else 'under_review' end,
     submitted_at=now(),published_at=case when v_employee then now() else null end,reviewed_by=null,review_note=null
 from academy.resources r
 where v.id=p_version_id and v.resource_id=r.id and r.created_by=p_user_id and v.submitted_by=p_user_id and v.status='draft'
 returning v.resource_id,v.status into v_resource_id,v_status;
 if v_resource_id is null then raise exception 'draft_not_found_or_not_submittable'; end if;
 update academy.resources set updated_at=now() where id=v_resource_id;
 insert into academy.activity_log(actor_id,event_type,resource_id,version_id,details)
 values(p_user_id,case when v_employee then 'employee_page_published' else 'page_submitted' end,v_resource_id,p_version_id,jsonb_build_object('status',v_status,'employeeVerified',v_employee));
 return jsonb_build_object('versionId',p_version_id,'status',v_status,'employeePublished',v_employee);
end; $$;
revoke all on function public.academy_submit_draft(uuid,uuid) from public,anon,authenticated;
grant execute on function public.academy_submit_draft(uuid,uuid) to service_role;
