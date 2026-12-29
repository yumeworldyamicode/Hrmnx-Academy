-- Applied to the shared KiKi/Hrmnx Supabase project.
-- This migration creates an isolated, non-exposed schema for Academy.
-- No existing application tables, Auth configuration, or policies are changed.

create schema academy authorization postgres;

comment on schema academy is
  'Private internal schema for Hrmnx Academy. Public access is provided only through reviewed API surfaces.';

revoke all on schema academy from public;
revoke all on schema academy from anon;
revoke all on schema academy from authenticated;
revoke all on schema academy from service_role;

alter default privileges for role postgres in schema academy
  revoke all on tables from public, anon, authenticated, service_role;

alter default privileges for role postgres in schema academy
  revoke all on sequences from public, anon, authenticated, service_role;
