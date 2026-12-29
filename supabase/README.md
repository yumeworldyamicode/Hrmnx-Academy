# Supabase setup

Academy uses the existing shared KiKi/Hrmnx Supabase project (`bftgnubawqwvpbqkldpm`, region `ap-northeast-1`). Academy is isolated in its own private `academy` schema. This directory contains migration guidance.

## Before connecting a project

1. Use the existing KiKi/Hrmnx Supabase project; do not create a new project.
2. Keep the database password and all secret keys outside Git.
3. Record the project reference (the short project identifier) in your local environment.
4. Install and authenticate the Supabase CLI.
5. Initialize the project configuration and create timestamped migrations using the CLI.

## Planned configuration

- Supabase project: `bftgnubawqwvpbqkldpm` (shared KiKi/Hrmnx project)\n- Internal database schema: `academy`
- Public API: `https://academy.hrmnx.site/api/v1/`
- Identity: Nemawashi, subject to OIDC/JWT compatibility validation.
- Storage: separate public and private buckets with explicit object policies.

## Important

Do not deploy an unreviewed schema. The data model in `docs/DATABASE.md` is a design specification. Migration SQL, RLS policies, grants, triggers and publication functions must be implemented and tested together.

Never commit `.env`, database passwords, Supabase secret keys or service-role keys.
