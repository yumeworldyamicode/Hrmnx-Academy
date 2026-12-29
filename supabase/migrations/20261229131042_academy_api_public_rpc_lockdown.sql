-- Public reads are served by academy-api. Keep the underlying SECURITY DEFINER
-- RPCs callable only by the Edge Function's service-role client.
revoke all on function public.academy_public_list(text,text,text,integer) from public, anon, authenticated;
revoke all on function public.academy_public_resource(text,text) from public, anon, authenticated;
grant execute on function public.academy_public_list(text,text,text,integer) to service_role;
grant execute on function public.academy_public_resource(text,text) to service_role;
