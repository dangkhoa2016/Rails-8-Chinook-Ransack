# Application architecture

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](ARCHITECTURE.vi.md)

[Documentation index](README.md)

Rails 8 Chinook Ransack is a conventional Rails MVC application, not a collection of microservices.

## Request flow

1. A browser sends a request through Rails routing. Devise authenticates the account; Pundit checks resource permissions.
2. The controller delegates structured filtering to the [search services](../app/services/search). Allowlisted attributes and associations constrain Ransack queries.
3. Active Record applies relational queries, validations and database transactions. Pagy 43 paginates resource and related-record queries on the server; SQLite FTS5 accelerates track-name substring search.
4. Shared views and helpers render tables, cards, filter panels and modal forms. Turbo and Stimulus update the workspace without a separate SPA.

Related detail views share a Pagy-backed collection component for seven associations. Native Turbo Stream updates replace only the contents of the record-scoped collection; the detail header and View All navigation remain intact. Ordinary HTML requests and Turbo form redirects still render full detail pages, while report tables use independent Turbo Frames over in-memory aggregates.

## Data and access

The [models](../app/models) represent the Chinook catalog/store, saved views, audit events, accounts and role grants. Each user has one role; grants are defined by the application. [Policies](../app/policies) protect actions, not just navigation visibility. Session revision changes invalidate existing sessions when an administrator changes role or lock state.

Bulk updates and dependent deletions are transactional. The deletion plan checks grants across affected resources, verifies a time-limited confirmation against the selected records and rejects employee deletions that require reassignment. Audit events record successful changes and filter field names, rather than complete submitted filter values.

## Reporting and activity

The [report queries](../app/queries/reports) validate filters, aggregate matching transactions and resolve scoped detail rows. Report policies require page access and source-resource read access, with a separate CSV grant. The shared report view renders metric cards and chart tabs; Stimulus initializes visible charts and Turbo Frames paginate tables in memory. Reporting uses the existing database and Rails stack. See the [Reports & Analytics guide](REPORTS.md).

Successful account actions and explicit report filters/exports contribute to administration activity. Audit events retain changed field names, not submitted sensitive values.

## Runtime boundaries

SQLite, a single Rails/Puma process and in-process Action Cable keep the sample application self-contained. There is no required Redis server or independent frontend service. See [deployment](DEPLOYMENT.md) for operational limits, and [study notes](../manual/README.md) for read-only query examples.
