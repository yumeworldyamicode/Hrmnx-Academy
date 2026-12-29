# Hrmnx Academy — Database design

This document defines the intended relational model. It is a design specification, not a deployable migration. SQL migrations will be generated and tested after the dedicated Supabase project and local Supabase CLI workflow are available.

## 1. Schema boundary

Use the existing shared KiKi/Hrmnx Supabase project (`bftgnubawqwvpbqkldpm`). Keep Academy application tables in the private `academy` schema and expose only a carefully designed API surface through reviewed Edge Functions or a separate, explicitly exposed API schema. Do not expose the internal `academy` schema through the Data API. Preserve all existing Auth configuration and other services' tables.

All tables containing user or editorial data require row-level security or access through narrowly scoped server-side functions. Public views must use security-invoker semantics where supported, or be placed behind an API layer that enforces publication visibility.

## 2. Core tables

### Identity and authorization

- `academy_members`: local Academy profile keyed to the trusted Nemawashi subject identifier.
- `academy_member_roles`: many-to-many role assignments, with grantor and timestamps.
- `academy_resource_permissions`: explicit resource-level grants for exceptional private collaboration.

Do not use mutable user profile metadata as an authorization source. Provision member records through a verified identity flow. Prevent duplicate identity linking and require a trusted subject identifier.

### Resource registry

- `academy_resources`: canonical resource identity, type, permanent reference, visibility, owner, official-record classification and timestamps.
- `academy_resource_identifiers`: external identifiers and aliases, with issuer/type and uniqueness constraints.
- `academy_resource_versions`: immutable language-specific content revisions, author, status, content payload and publication metadata.

The resource registry owns the stable public reference. Allocate the numeric portion transactionally using a database sequence or dedicated counter per resource prefix. Issue the identifier once and prohibit updates or reuse. A resource's prefix must be derived from a constrained resource type, not arbitrary client input.

### Specialized resource data

Use type-specific tables where fields have meaningful constraints and query needs. Initial candidates:
- `academy_article_details`
- `academy_research_details`
- `academy_archive_details`
- `academy_dataset_details`
- `academy_person_details`
- `academy_organization_details`
- `academy_collection_details`

Each detail row should have a one-to-one foreign key to the resource registry. Enforce that the detail type matches the parent resource type through a trigger or controlled write function.

### Authorship and sources

- `academy_authors`: normalized author identity, which may represent a linked Academy member or an external author.
- `academy_resource_authors`: ordered authorship/credit relationship for resources, including affiliation and contribution statement.
- `academy_sources`: bibliographic source records with DOI, ISBN, ISSN, URL and publication metadata.
- `academy_citations`: citations from a specific resource version to another Academy resource or an external source, with locator and context.

A citation must target exactly one of an internal resource or external source. Enforce this with a CHECK constraint. Preserve the cited version when version-specific citation accuracy matters.

### Relationships and collections

- `academy_resource_relations`: typed directed relationships between resources, with optional context and provenance.
- `academy_collections`: collection-specific metadata.
- `academy_collection_items`: ordered membership of resources in collections.

Use uniqueness constraints to prevent duplicate identical relationships and collection membership.

### Editorial workflow

- `academy_submissions`: contribution or revision proposals, submitter, target resource (if any), language and state.
- `academy_reviews`: reviewer decisions and rationale, attached to a submission and optionally a version.
- `academy_revision_requests`: structured correction requests against published resources.
- `academy_activity_log`: append-only audit events for sensitive editorial and administrative operations.

Reviews and submissions are private by default. Public APIs must not reveal reviewer notes, private attachments or pending editorial content.

### Attachments

- `academy_attachments`: metadata for storage objects, owning resource/version/submission, visibility, MIME type, size, checksum and uploader.
- Store bytes in Supabase Storage; do not store large files in Postgres.
- Validate file type, size, ownership and publication status server-side.

## 3. Versioning and publication invariants

1. Resource identity is stable; content changes create new versions.
2. A version is scoped to one resource and one language.
3. At most one current published version exists per resource and language.
4. A draft cannot be publicly visible.
5. A version becomes current only through an authorized, atomic publication operation.
6. Publishing records the approving editor and publication timestamp.
7. Superseded versions remain available to authorized history views.
8. Translation versions are reviewed independently.
9. Official Hrmnx records are explicitly marked and require an institutional publication authority.
10. Archived resources retain their identifiers and provenance.

Use partial unique indexes for current published versions and controlled transactional functions for state transitions. Do not rely on client-side checks to enforce publication rules.

## 4. Access model

| Data | Anonymous | Member | Reviewer/editor |
|---|---|---|---|
| Published public resource | Read | Read | Read |
| Private draft | No | Own/authorized | Authorized scope |
| Submission | No | Own | Assigned/authorized |
| Review notes | No | No | Assigned/authorized |
| Role assignments | No | Read own effective roles only | Admin workflow |
| Audit log | No | No | Restricted admin |
| Public attachments | Read if published | Read | Read |
| Private attachments | No | Owner/authorized | Authorized scope |

RLS policies must be designed per table and operation. An authenticated role alone is not sufficient authorization. UPDATE policies require both USING and WITH CHECK ownership/permission predicates.

## 5. Indexing and search

Plan indexes for:
- Resource type, visibility and publication state.
- Permanent reference identifier.
- Version resource/language/status/current marker.
- Normalized title and slug per language.
- DOI/ISBN/ISSN and external identifiers.
- Citation source and target.
- Relationship source/target/type.
- Submission state, assignee and timestamps.
- Full-text search over published title, summary and content.

Search indexing must only include content permitted for public discovery. Private drafts and review material must not leak through search results or autocomplete.

## 6. Data integrity

- Use foreign keys with deliberate delete behavior; preserve published provenance.
- Use CHECK constraints for enums and mutually exclusive fields.
- Use unique constraints for normalized external identifiers where issuer scope is known.
- Use immutable revision records rather than overwriting published content.
- Add created/updated timestamps and trusted actor references.
- Use append-only audit events for role changes, publication, archival and permission changes.
- Validate language tags and content structure in trusted server-side code.
- Keep timestamps in `timestamptz`.

## 7. Migration and verification plan

Before deployment:
1. Confirm access to the existing KiKi/Hrmnx Supabase project (`bftgnubawqwvpbqkldpm`).
2. Initialize the Supabase CLI project and create migrations with `supabase migration new`.
3. Implement schema, indexes, functions, grants and RLS in staged migrations.
4. Test clean database setup and upgrade behavior locally.
5. Test anonymous, member, reviewer and administrator access paths.
6. Run Supabase security advisors and resolve findings.
7. Deploy to a non-production environment first.
8. Record the project reference in local/deployment configuration without committing secrets.

Never place service-role keys, database passwords or access tokens in repository files.
