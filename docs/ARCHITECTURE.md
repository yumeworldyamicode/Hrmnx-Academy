# Hrmnx Academy — Architecture

## 1. Purpose

Academy is Hrmnx's shared knowledge and reference infrastructure. It combines encyclopedia publishing, research dissemination, archival collections, bibliographic references and institutional documentation.

The platform is not a collection of unrelated content sections. Every publishable item is represented by a resource with a stable identity and reusable relationships.

## 2. Architectural principles

- **Resource-first:** every article, paper, archive item, dataset, profile, organization and collection has a resource identity.
- **Stable identity:** public reference identifiers do not change when titles, slugs or URLs change.
- **Multilingual by design:** translations are language-specific versions of one resource, with independent review and publication states.
- **Review before official publication:** community contributions are welcome; publication and verification require editorial approval.
- **Open reading:** published public resources can be read without signing in.
- **Least privilege:** private drafts, submissions, reviews and restricted records are not exposed through public APIs.
- **API-mediated integration:** Hrmnx services consume structured API responses and canonical references rather than querying Academy's database directly.
- **Auditable publishing:** editorial decisions and version history are retained.

## 3. High-level components

### Web application

The Academy website provides discovery, resource reading, search, contributor workspaces, research submission and editorial review interfaces.

### Identity integration

Nemawashi is the identity provider. Academy maintains local member profiles and Academy-specific roles.

Preferred integration is OIDC with discovery metadata and asymmetrically signed JWTs. If Nemawashi cannot provide a compatible OIDC interface, implement a narrowly scoped authentication bridge. Do not trust user-editable profile metadata for authorization.

### Academy database

The existing shared KiKi/Hrmnx Supabase project stores resources, versions, authors, citations, relationships, submissions, reviews, permissions and audit events. Academy's objects are isolated in the private `academy` schema; existing service tables and Auth remain shared and untouched.

### Storage

Use separate storage buckets and policies for:
- Publicly readable publication and archive assets.
- Public media associated with published resources.
- Private submission attachments.
- Restricted editorial files.

Storage access must follow the parent resource or submission's visibility and publication state.

### API

Base path: `/api/v1/`

Public endpoints expose only published public data. Authenticated endpoints support a member's own drafts and submissions. Editorial endpoints require explicit Academy roles and server-side authorization.

## 4. Resource model

A resource is the canonical identity for a piece of knowledge or an entity. Its type determines which specialized detail records may accompany it.

Initial resource types:
- `article`
- `research`
- `archive`
- `dataset`
- `person`
- `organization`
- `collection`
- `media`
- `document`

Each resource has:
- An immutable internal UUID.
- A permanent human-readable Academy reference.
- A type.
- Visibility and lifecycle state.
- One or more language-specific versions.
- Optional specialized metadata.
- Authorship and provenance.
- Relationships to other resources and external sources.

Example identifiers:
- `HRA-ART-000001`
- `HRA-RES-000001`
- `HRA-ARC-000001`
- `HRA-DAT-000001`
- `HRA-PER-000001`
- `HRA-ORG-000001`
- `HRA-COL-000001`
- `HRA-MED-000001`
- `HRA-DOC-000001`

Identifiers must never be reassigned, recycled or edited after issuance.

## 5. Publishing lifecycle

Proposed states:
- `draft`
- `under_review`
- `published`
- `revised`
- `archived`

A resource may have multiple versions. Only one version per language may be the current published version. A translation can be in review while another language is already published.

Publishing and replacing the current published version must be transactional. Review decisions must be recorded with reviewer, timestamp, decision and rationale.

## 6. Roles

Academy roles:
- `contributor`
- `author`
- `reviewer`
- `editor`
- `senior_editor`
- `administrator`

A member can hold multiple roles. Roles are assigned by trusted administrative workflows, not by client-editable profile fields.

Visitors have no account. Signed-in members can manage their own permitted drafts and submissions. Reviewers and editors receive only the permissions needed for their work.

## 7. Knowledge graph

Initial relationship types:
- `cites`
- `references`
- `related_to`
- `authored_by`
- `published_by`
- `part_of`
- `derived_from`
- `supersedes`
- `documents`
- `translates`

Relationships should support provenance and optional descriptive context. Avoid storing a relationship that can be derived reliably from a normalized foreign key unless it adds graph meaning.

## 8. Hrmnx service integration

Services such as Nemawashi, Clear, OCO, HOSHI, Hello? and Yukou may link to or retrieve Academy resources.

Integrations should use:
- Stable Academy reference identifiers.
- Public API responses for public resources.
- Authenticated service credentials for approved restricted operations.
- Canonical URLs for human navigation.

No client application may contain a Supabase service-role or secret key.

## 9. Deployment environments

Keep local development, preview and production configuration separate. Secrets belong in environment configuration, never in Git.

The shared KiKi/Hrmnx project is `bftgnubawqwvpbqkldpm` (region `ap-northeast-1`). Keep Academy migrations separately named and scoped to the `academy` schema.

## 10. Decisions still requiring implementation validation

- Confirm Nemawashi's actual OIDC/JWT capabilities before selecting the production login flow.
- Finalize resource type and specialized metadata constraints.
- Define API rate limits, pagination and versioning policy.
- Define file size, MIME type and retention rules.
- Establish editorial conflict handling and appeal/correction workflow.
