# Contributing to Hrmnx Academy

Hrmnx Academy accepts contributions from signed-in Hrmnx account holders.

## What contributors can do

- Create a new resource page in any supported section.
- Save unfinished work as a private draft.
- Submit a draft for editorial review.
- Suggest a revision to an existing published resource.
- Track the review status of their own submissions.

New pages and revisions are not public until an editor approves them. Publishing a new language version does not replace or unpublish other language versions.

## Resource identifiers

Academy assigns permanent identifiers when a page is created:

| Resource type | Identifier prefix |
| --- | --- |
| Encyclopedia article | HRA-ART- |
| Research | HRA-RES- |
| Archive | HRA-ARC- |
| Dataset | HRA-DAT- |
| Person | HRA-PER- |
| Organization | HRA-ORG- |
| Collection | HRA-COL- |
| Media | HRA-MED- |
| Document | HRA-DOC- |

The identifier does not change when a title or URL changes.

## Employee verification

Active Hrmnx employees are automatically identified from the shared `public.employees` record for their authenticated account. Academy displays its blue verified SVG beside their author name. This is a display identity marker only; it does not grant editorial permissions.

The badge is never read from editable profile metadata and cannot be selected by a user.

## Editorial permissions

Contributor access is available to signed-in users. Reviewer and editor permissions are assigned separately in the private Academy role registry. Employee status alone does not grant publishing or review privileges.

## Technical boundary

Academy content and review records are stored in the private `academy` schema of the shared KiKi/Hrmnx Supabase project. Browser clients do not receive direct access to those tables. The `academy-api` Edge Function verifies account sessions and routes requests through narrowly scoped database functions.
