# Hrmnx Academy

**The knowledge, research and reference infrastructure of Hrmnx.**

Hrmnx Academy is a multilingual knowledge platform for encyclopedia articles, research publications, archives, datasets, institutional records, people, organizations and curated collections.

Its central principle is:

> Everything in Academy is a resource, and every resource can be referenced by every other resource.

## Platform

- Website: [academy.hrmnx.site](https://academy.hrmnx.site)
- Repository: [yumeworldyamicode/Hrmnx-Academy](https://github.com/yumeworldyamicode/Hrmnx-Academy)
- Identity provider: Nemawashi
- Database: shared KiKi/Hrmnx Supabase project (`bftgnubawqwvpbqkldpm`), isolated in the `academy` schema
- API base: `https://academy.hrmnx.site/api/v1/`

## Core areas

1. **Encyclopedia** — reviewed, interconnected knowledge articles.
2. **Research** — research papers, working papers and scholarly outputs.
3. **Archives** — documents, media, historical material and records.
4. **References** — bibliographic sources and reusable citations.
5. **People & Organizations** — contributor profiles, researchers and institutions.
6. **Collections** — curated groups of resources.

Hrmnx Official Records are explicitly classified as institutional records and kept distinct from independent community research.

## Publishing

Academy uses a hybrid publishing model. Public resources are readable without an account. Community members may contribute, while publication and verification require editorial review. Drafts, private research collections and editorial material are access-controlled.

Translations share one resource identity but have independent language-specific content and review histories.

## Repository layout

- `docs/` — architecture, data model, security and implementation decisions.
- `supabase/` — Supabase project configuration and database work.
- `src/` — application source (to be added during frontend implementation).

## Project status

Architecture and database design are being prepared. Academy's private `academy` schema has been initialized in the existing KiKi/Hrmnx Supabase project. Application tables and API endpoints are not deployed yet.

See [Architecture](docs/ARCHITECTURE.md) and [Database design](docs/DATABASE.md).
