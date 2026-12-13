# Changelog

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](CHANGELOG.vi.md)

## [1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) — 2026-12-14

First stable release. See the linked release for the exact source revision, CI results and multi-architecture container digests.

### Features and improvements

- Optional trusted HTTPS iframe embedding via environment configuration, with partitioned secure sessions; default frame denial retained.
- Rails 8.1, Ruby 3.4.13, Node.js 26, Pagy 43, locked application dependencies and a multi-stage Docker build published for AMD64 and ARM64.
- Shared catalog/store workspace with relational search, FTS5, saved views, CSV export, tables and cards.
- Seven related-detail collections with server-side pagination, native Turbo Stream updates and filtered resource links.
- Transactional bulk operations, explicit dependent-deletion confirmation and responsive filter panels.
- Configurable roles and grants, user administration, session invalidation and timestamp-filtered activity history.
- Opt-in sample data restoration, bilingual documentation, screenshot gallery and continuous integration.
- Six report pages with aggregates, configurable access, filters, metric and row drill-downs, lazy chart initialization, Turbo Frame pagination and CSV exports.
- Successful account actions and report filter/export auditing, localized registration errors and responsive report tables.

### Reliability and correctness

- Render remote choice labels as text and preserve punctuation in lookup searches; isolate lookup pagination and cache keys from list preferences.
- Reject stale or incomplete bulk edits atomically; include records with zero associations in aggregate count ranges.
- Validate employee manager references and enforce a deferred foreign key. Existing orphan references must be resolved before migration; data is not silently removed.
- Record filter audit events only on explicit application and count self-registrations from retained registration events, not administrator-created accounts.

See the [README](README.md) for setup and the current application scope.
