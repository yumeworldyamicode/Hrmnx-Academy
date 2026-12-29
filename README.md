# Hrmnx Academy

**The knowledge, research and reference infrastructure of Hrmnx.**

Hrmnx Academy is a multilingual knowledge platform for encyclopedia articles, research publications, archives, datasets, institutional records, people, organizations and curated collections.

Its central principle is:

> Everything in Academy is a resource, and every resource can be referenced by every other resource.

## Platform

- Website: [academy.hrmnx.site](https://academy.hrmnx.site)
- Repository: [yumeworldyamicode/Hrmnx-Academy](https://github.com/yumeworldyamicode/Hrmnx-Academy)
- Identity provider: Nemawashi / shared Hrmnx accounts
- Database: shared KiKi/Hrmnx Supabase project (`bftgnubawqwvpbqkldpm`), isolated in the private `academy` schema
- Contribution API: `https://bftgnubawqwvpbqkldpm.supabase.co/functions/v1/academy-api`

## Core areas

1. **Encyclopedia** — reviewed, interconnected knowledge articles.
2. **Research** — research papers, working papers and scholarly outputs.
3. **Archives** — documents, media, historical material and records.
4. **References** — bibliographic sources and reusable citations.
5. **People & Organizations** — contributor profiles, researchers and institutions.
6. **Collections** — curated groups of resources.

Hrmnx Official Records are explicitly classified as institutional records and kept distinct from independent community research.

## Publishing

Public resources are readable without an account. Signed-in Hrmnx account holders can create pages, save drafts, submit new resources for review and suggest revisions to published pages. Nothing becomes public until an editor approves it.

Each resource receives a permanent HRA identifier. Language versions share the resource identity but have independent content and review histories.

Active Hrmnx employees are automatically identified from the trusted `public.employees` table and receive the Academy blue verified SVG beside their author name. Employee verification does not grant editorial permissions.

See [Contributing to Academy](docs/CONTRIBUTING.md) and [Database design](docs/DATABASE.md).

## Repository layout

- `docs/` — architecture, data model, contribution workflow and implementation decisions.
- `supabase/migrations/` — database migrations.
- `supabase/functions/` — Edge Functions.
- `images/` — interface assets.
