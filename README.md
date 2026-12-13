# Rails 8 Chinook Ransack

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](README.vi.md)

[![CI](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/actions/workflows/ci.yml)
![Ruby 3.4.13](https://img.shields.io/badge/Ruby-3.4.13-CC342D) ![Rails 8.1](https://img.shields.io/badge/Rails-8.1-CC0000) ![Ransack](https://img.shields.io/badge/Search-Ransack-606060) ![Hotwire](https://img.shields.io/badge/UI-Hotwire-606060) ![SQLite](https://img.shields.io/badge/Database-SQLite-003B57) [![MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE) [![Release](https://img.shields.io/badge/Release-v1.0.0-blue)](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) [![GHCR](https://img.shields.io/badge/GHCR-Public-2496ED)](https://github.com/users/dangkhoa2016/packages/container/package/rails-8-chinook-ransack)

**Advanced Relational Search · Music Catalog & Store Management · Business Analytics**

Rails 8 Chinook Ransack transforms the classic Chinook sample database into a full-stack Rails application for exploring, searching, managing and analyzing a connected music-store dataset.

Built around reusable Ransack search services, SQLite FTS5 (Full-Text Search 5) and Hotwire, it combines multi-level association queries, interactive workspaces, transactional bulk operations, configurable role-based access and integrated reporting — in a conventional Rails MVC architecture without a separate SPA or external search service.

[Quick start](#quick-start) · [Highlights](#engineering-highlights) · [Features](#features) · [Reports](#reports--analytics) · [Testing](#testing-and-code-quality) · [Technology stack](#technology-stack) · [Architecture](#application-architecture) · [Docker](#docker-and-production) · [Screenshot gallery](SCREENSHOTS.md)

## Quick start

Install Ruby 3.4.13 with Bundler, Node.js 26, Yarn Classic 1.22, Git, and the SQLite 3.34+ CLI with FTS5 and the trigram tokenizer.

On Ubuntu/Debian, example system packages for setup and native gem compilation (not a replacement for your platform's Ruby or Node.js installation guide):

```bash
sudo apt-get update
sudo apt-get install -y build-essential git pkg-config libyaml-dev libsqlite3-dev sqlite3
```

Before running `bin/setup`, check which SQLite CLI is selected by `PATH` and whether it can create an FTS5 table with the trigram tokenizer:

```bash
command -v sqlite3
sqlite3 --version
sqlite3 :memory: "CREATE VIRTUAL TABLE fts_check USING fts5(name, tokenize='trigram');"
```

The last command must succeed. If it reports `no such module: fts5` or an unsupported tokenizer, install a compatible SQLite CLI and adjust `PATH`. Checking the SQLite version alone is not sufficient. If a previous setup left a database without its FTS5 table, back up that database before recreating it; do not delete data you need to retain.

Before setup, supply `ADMIN_EMAIL` and `ADMIN_PASSWORD` from your private environment or secret store. Seed passwords require at least 16 characters. To try the Viewer workflow, also supply both `USER_EMAIL` and `USER_PASSWORD`. Never commit credentials or put passwords in shell history.

Then clone the repository and run:

```bash
git clone https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack.git
cd Rails-8-Chinook-Ransack
yarn install --frozen-lockfile
bin/setup
unset ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD
bin/dev
```

Open [http://localhost:3000](http://localhost:3000). Sign in using your privately configured account. There are no default seed credentials.

1. Sign in as Viewer, select **English**, then open **Music → Albums** and filter by artist `AC/DC`.
2. Open an album to see its tracks. **Back to results** restores your search, filters, sorting, and display mode.
3. Save the view to your account, share the filtered URL, or export the matching rows as CSV.
4. As an admin, open **Reports & Analytics** to explore the six reporting pages, filter by date and export the matching statistics.
5. As an admin, select records to preview a bulk edit or deletion. After submitting, open **Activity log** to see the changes.

Use `bin/rails db:seed` to finish a previously interrupted demo import. To delete the development database and restore the original sample data, run `RAILS_ENV=development bin/rails db:reset` (destructive; local development only).

## Project at a glance

![Business analytics overview — English, light theme](screenshots/reports-overview-light-en.png)

| Data and search | Operations and analytics | Engineering quality |
| --- | --- | --- |
| 11 resource groups · 15,607 sample rows | 80 permission keys · 6 reporting pages | [CI results](.github/workflows/ci.yml) |
| 92 search field declarations · 12 Ransack-enabled models | 40 KPI cards · 32 analytical sections | 100% Ruby app/ line coverage gate |

[Release v1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) · [Public Docker image](https://github.com/users/dangkhoa2016/packages/container/package/rails-8-chinook-ransack) · [35 screenshots](SCREENSHOTS.md)

## Documentation

[Documentation index](docs/README.md) · [Reports & Analytics](docs/REPORTS.md) · [Changelog](CHANGELOG.md) · [License notes](LICENSE-NOTES.md) · [Contributing](.github/CONTRIBUTING.md) · [Security](.github/SECURITY.md) · [Support](.github/SUPPORT.md)

## Engineering highlights

### Advanced relational search and hybrid FTS5

**Ransack is the query layer, not just a search box.** All 11 catalog and store controllers share a filtering pipeline. Twelve models explicitly allowlist searchable attributes and associations. The search services contain 92 literal field declarations and the application has 17 direct Ransack call sites (static source counts, not counts of independently tested predicates).

Search through multi-level associations, combine OR predicates, choose multiple related records with server-side autocomplete, and apply numeric or date ranges. For supported track-name searches, SQLite FTS5 trigram indexing narrows candidates before Ransack applies the original predicates. No separate search server is required.

![Advanced album filters](screenshots/albums-filters-light-en.png)

```mermaid
flowchart LR
    UI["Search workspace"] --> S["Search definitions + parser"]
    S --> F["Shared Filterable"]
    F --> N["Active Record scopes / optional FTS5"]
    N --> R["Ransack predicates"]
    R --> Q["Filtered relation"]
    Q --> P["Pagy + Hotwire"]
    Q --> E["CSV export"]
```

For example, this query traverses invoice line → invoice → customer:

```ruby
InvoiceLine.includes(:customer)
  .ransack(invoice_customer_first_name_or_invoice_customer_last_name_cont: query)
  .result
```

The [search services](app/services/search) and [Filterable concern](app/controllers/concerns/filterable.rb) map accepted inputs to predicates or explicit Active Record scopes. The same filtered relation powers browsing and unpaginated CSV export; Pundit separately enforces authorization. Explore the [query examples](manual/README.md).

### Interactive workspaces with Hotwire

Switch between table and card layouts, save personal views, share filtered URLs, configure sorting and page size, and return from record details with your search context intact. Seven related collections use native Turbo Streams and Pagy to replace only the related-record area. Report tables use independent Turbo Frames, preserving charts and KPI cards. No separate SPA is required.

### Transactional bulk operations and fine-grained permissions

Preview edits and dependency-aware deletions for up to 50 records. Invalid changes roll back transactionally; optional fields can be cleared. Manage custom roles using 80 permission keys (61 configurable), protect the last available administrator, and invalidate sessions when roles or lock state change.

![Dependency-aware deletion preview](screenshots/bulk-delete-dependencies-light-en.png)

### Auditability and integrated business analytics

Filter activity by actor, action and timestamp to the second. Audit events record field names rather than passwords or submitted filter values. Six reporting pages offer 40 KPI cards and 32 analytical sections, Chart.js visualizations, date and grouping controls, drill-down links and CSV exports. An explicitly enabled demo reset restores the 15,607 bundled rows transactionally while preserving accounts, roles, permissions, saved views and audit history.

![Activity log](screenshots/admin-activity-log-light-en.png)

## Features

| Area | Capabilities |
| --- | --- |
| Catalog and store | Eleven resource groups with relational navigation and reusable table/card layouts |
| Search | Association filters, ranges, remote autocomplete, sorting, pagination and shareable filtered URLs |
| Data access | Track-name substring search using SQLite FTS5, relational indexes and unique playlist membership constraints |
| Workspace | Personal saved views, CSV exports and preserved search context when returning from details |
| Related records | Seven detail collections with server-side Pagy pagination, Turbo Stream updates and links to filtered resource lists |
| Bulk operations | Explicit selection and preview for up to 50 records; transactional edits roll back on invalid changes; optional fields can be cleared; dependent deletions require preview and confirmation |
| Access and accountability | Devise authentication, Pundit policies, user and role management, administration metrics and a filterable activity log |
| Reports & Analytics | Six pages with aggregates, analytical filters, Chart.js, metric and table-row drill-downs, Turbo Frame pagination and CSV export |
| Interface | Responsive Bootstrap and Hotwire UI in English and Vietnamese, with persistent light/dark mode |

![Albums in card mode — English, light theme](screenshots/albums-cards-light-en.png)

![Role permission matrix — English, light theme](screenshots/admin-permissions-light-en.png)

See the [screenshot gallery](SCREENSHOTS.md) for filters, bulk selection, dark mode and mobile views.

## Reports & Analytics

| Page | Analysis |
| --- | --- |
| Overview | Invoice and item revenue, reconciliation, trends and units sold |
| Sales | Invoice counts, billing locations and revenue by artist, album and genre |
| Customers | Spending, purchase frequency, geography and first purchases |
| Music | Catalog composition, sales rankings, unsold tracks and playlists |
| Employees | Revenue by current customer assignment, team structure and job titles |
| Administration | Accounts, roles, effective permissions and audit activity |

Across the six pages, the application displays 40 metric cards and 32 analytical sections, counting repeated metrics on different pages. Select a date range and group by day, month, quarter or year. Metrics and table rows link to scoped detail pages; charts initialize when their tabs become visible, while Turbo Frames paginate each table independently. Report CSV exports retain all matching results. See the [report guide](docs/REPORTS.md) for definitions, access rules and interpretation limits.

![Sales analytics — English, light theme](screenshots/reports-sales-light-en.png)

## Technology stack

| Layer | Technologies |
| --- | --- |
| Runtime and web | Ruby 3.4.13, Rails 8.1, Puma |
| Data and search | Active Record, SQLite, FTS5, Ransack, Pagy 43 |
| Identity and access | Devise, Pundit |
| Interface | Hotwire (Turbo and Stimulus), Bootstrap 5, Bootstrap Icons, Choices, Chart.js 4 |
| Frontend tooling | Importmap, Sprockets, cssbundling-rails, Sass, PostCSS, Node.js 26, Yarn Classic 1.22 |
| Quality | Minitest, Capybara, Selenium, SimpleCov, RuboCop |
| Delivery | Docker, GitHub Actions |

See [Gemfile.lock](Gemfile.lock), [package.json](package.json) and [yarn.lock](yarn.lock) for dependency details.

## Application architecture

A conventional Rails MVC application. Controllers use Devise and Pundit to authenticate and authorize requests, delegate to shared search services, verify bulk operation plans or query reports. Active Record handles persistence and transactions; shared views combine Hotwire and Chart.js to present results.

Resource lists use Pagy 43 for server-side pagination. Seven detail collections (artist albums, album tracks, playlist tracks, customer invoices, invoice lines, genre tracks and media type tracks) use Pagy with Turbo Stream updates scoped to the related-record area. View All opens the corresponding filtered resource list. Report tables instead paginate aggregated results in memory with independent Turbo Frames; Stimulus initializes Chart.js when each chart tab becomes visible.

```mermaid
flowchart TD
    B["Browser · Bootstrap / Hotwire / Stimulus / Chart.js"] --> C["Rails routes and controllers"]
    A["Devise / Pundit"] -.-> C
    C --> S["Search definitions and filter parser · Ransack"]
    C --> U["Bulk operation preview and verification"]
    C --> R["Report filters and aggregates"]
    C --> M["Active Record · transactions and audit"]
    S --> M
    U --> M
    R --> M
    M --> D["SQLite · relational indexes / FTS5"]
    C --> V["Shared views and helpers · Pagy pagination"]
    V --> B
```

| Path | Responsibility |
| --- | --- |
| [app/controllers](app/controllers) | HTTP requests, resource actions, pagination and bulk operations |
| [app/models](app/models) | Associations, validations and data integrity |
| [app/policies](app/policies) | Role-based authorization |
| [app/services/search](app/services/search) | Reusable filter definitions, parsing and relational search |
| [app/queries/reports](app/queries/reports) | Report filters, aggregate metrics and scoped details |
| [app/helpers](app/helpers), [app/views](app/views), [app/javascript](app/javascript) | Shared UI, forms and interactive behavior |
| [config](config), [db](db) | Runtime configuration, schema and sample data |
| [test](test) | Model, integration and browser tests |

Read-only [Active Record and Ransack examples](manual/README.md) are available for exploring the data model.

## Chinook sample dataset

Chinook represents a digital media store with artists, albums, tracks, playlists, customers, employees and invoices. The bundled dataset is stored in [11 CSV files](db/data) and loaded by a shared importer for initial seeding and demo restoration. It contains:

| Entity | Records |
| --- | ---: |
| Artists | 275 |
| Albums | 347 |
| Tracks | 3,503 |
| Genres | 25 |
| Media types | 5 |
| Playlists | 18 |
| Playlist tracks | 8,715 |
| Customers | 59 |
| Employees | 8 |
| Invoices | 412 |
| Invoice lines | 2,240 |

Counts describe the bundled sample rows, not a live or modified database. SQLite keeps setup self-contained and is suitable for this single-process demonstration. It is not a claim of production scalability. The application also manages playlist memberships, saved views and audit events. See [data attribution](THIRD_PARTY_NOTICES.md).

## Authentication and roles

| Capability | Administrator | Editor (default) | Viewer (default) |
| --- | --- | --- | --- |
| Browse and search catalog and store records; export CSV | Yes | Yes | Yes |
| Manage own saved views and profile | Yes | Yes | Yes |
| Create and update resource records; bulk update | Yes | Yes | No |
| Delete records; bulk delete | Yes | No | No |
| View business reports | Yes | No (configurable) | No (configurable) |
| Export report CSV (requires report access) | Yes | No (separate grant) | No (separate grant) |
| View administration analytics | Yes | No | No |
| Manage users, roles and permissions; view activity log | Yes | No | No |
| Reset sample data (explicit demo opt-in) | Yes | No | No |

Each user has one role. Administrator grants are protected; Viewer, Editor and custom roles can be configured with resource-specific create, update, delete, bulk update and bulk delete permissions. All signed-in roles retain shared catalog/store read access, workspace CSV export and personal saved views. Viewer defaults to read-only access; changing its write or report grants also affects self-registered users.

The application defines 80 permission keys: 61 configurable grants and 19 fixed keys. The Administration menu provides user management, role editing and an effective-permission matrix. Business report access and report CSV export are separately configurable; administration analytics are administrator-only. See the [report guide](docs/REPORTS.md) for metric definitions and access rules.

Account locking uses Devise's existing lock/unlock policy. Administrative changes cannot remove the last available administrator; failed sign-in lockouts remain time-limited.

In production, Devise uses timed account unlocking when `CHINOOK_MAILER_HOST` is blank or unset; providing a nonblank host also enables email-based unlocking. Actual email delivery requires a configured sender (`CHINOOK_MAILER_SENDER`) and working mail service. Account unlocking and password reset are separate operations. Changing a user's role or lock state invalidates their existing sessions and remember-me cookies.

Self-registration creates a Viewer (the stored role key remains `user`); the submitted role cannot grant administrator access. Never publish administrator credentials. Review existing accounts and rotate exposed passwords before public deployment; changing seed variables does not update existing accounts.

The administrator activity log records successful record changes, administrative actions, sign-ins, sign-outs, registrations, profile updates with actual changes, and catalog or report filter submissions and CSV exports. Filter and profile audit events store field names rather than submitted values or passwords. User details show actions performed by or affecting that account. Plain browsing does not create audit events. Filter activity by actor, action and timestamp range to the second.

### Reset demo data

For an isolated demo, explicitly set `CHINOOK_DEMO_RESET=1` before starting the Rails process. An administrator can then open **Administration → Reset demo data** and confirm restoration of all eleven Chinook resources. The operation is transactional: modified and newly created catalog/store data is replaced with the bundled sample rows, while user accounts, roles, permissions, saved views and existing activity history are preserved. The reset page shows current record counts by resource. The reset adds an activity entry. The feature is disabled by default, including in production; never enable it for a database containing real business data.

## Development and configuration

`bin/dev` starts Rails and the asset watcher from `Procfile.dev`. Override the port with `PORT=4000 bin/dev`. To run Rails after a one-time asset build:

```bash
yarn build:css
bin/rails server
```

SQLite files live in `storage/`. Rails loads `db/structure.sql`, which includes the FTS5 index used for track name searches. Run `bin/rails db:migrate` to add the index and enforce unique playlist memberships in an existing database. See [env.sample](env.sample) for Rails environment, port, Puma thread and worker settings. Set environment variables explicitly for the target runtime; the sample file is not itself loaded automatically. Development uses the async Action Cable adapter.

## Testing and code quality

Run RuboCop to check Ruby syntax, common mistakes, and Rails conventions. CI runs the same check.

```bash
bundle exec rubocop
```

```bash
bin/rails test
yarn build:css
CHINOOK_SYSTEM_TEST=1 bin/rails test:system
```

The first command runs the non-system Rails tests with Minitest. The browser suite uses Capybara and Selenium with Chrome or Chromium. Set `CHROME_BIN` if you need to select a specific executable.

SimpleCov measures line and branch coverage. After building the frontend assets, measure line and branch coverage for Ruby files under `app/` in one run.

```bash
COVERAGE=1 CHINOOK_SYSTEM_TEST=1 SKIP_CSS_BUILD=1 PARALLEL_WORKERS=1 bin/rails test "test/**/*_test.rb"
```

Open `coverage/index.html` to see uncovered lines and branches. [GitHub Actions](.github/workflows/ci.yml) runs the same coverage command and enforces 100% Ruby application line coverage (not 100% branch coverage) on pushes to `main` and pull requests targeting `main`.

**Test results:** see the [CI workflow](.github/workflows/ci.yml) and [Release v1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) for the current published results. The CI badge tracks the main branch. See the [testing guide](docs/TESTING.md).

## Docker and production

Use Quick start for interactive development without a TLS proxy. Docker below evaluates the production runtime, not a one-command browser demo. The v1.0.0 container targets `linux/amd64` and `linux/arm64`. See [Release v1.0.0](https://github.com/dangkhoa2016/Rails-8-Chinook-Ransack/releases/tag/v1.0.0) for the published manifest digest and native build and smoke-test evidence. Docker automatically selects the appropriate architecture. Use a named SQLite volume:

```bash
docker pull ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0
export SECRET_KEY_BASE="$(openssl rand -hex 64)"
docker run --name rails-8-chinook-ransack --detach \
  --publish 127.0.0.1:3000:3000 \
  --env SECRET_KEY_BASE \
  --mount type=volume,source=chinook-data,target=/rails/storage \
  ghcr.io/dangkhoa2016/rails-8-chinook-ransack:v1.0.0
```

To build a separate image from the checked-out source instead, run `docker build -t rails-8-chinook-ransack .` and substitute that local image name.

Supply a stable `SECRET_KEY_BASE` from your deployment's secret store when recreating the container. Keep the `chinook-data` volume and back it up. The entrypoint prepares the database before Puma starts. The multi-stage image runs as a non-root user and excludes development/test dependencies.

Production redirects HTTP to HTTPS. Route browser traffic through a TLS-terminating reverse proxy that forwards `X-Forwarded-Proto: https` and can reach the bound host port. To check the local container directly, simulate the proxy header:

```bash
curl --fail --header 'X-Forwarded-Proto: https' http://127.0.0.1:3000/up
```

The default container is a single Puma process and uses the in-process async Action Cable adapter. Redis is not required. A multi-process or multi-host deployment would require a shared adapter and separate validation.

A fresh production database is empty by default. Development and explicitly enabled test seeding require private `ADMIN_EMAIL` and `ADMIN_PASSWORD` values. Production additionally requires `CHINOOK_DEMO_SEED=1`. All seed passwords require at least 16 characters; the Viewer pair (`USER_EMAIL`, `USER_PASSWORD`) is optional. Seed credentials do not rotate existing accounts.

For an isolated demo volume, inject these variables from your secret store for the seed command only:

```bash
docker exec --env CHINOOK_DEMO_SEED=1 \
  --env ADMIN_EMAIL --env ADMIN_PASSWORD \
  rails-8-chinook-ransack ./bin/rails db:seed
```

Optionally pass `--env USER_EMAIL --env USER_PASSWORD` after configuring both variables. Keep `CHINOOK_DEMO_SEED` disabled at normal runtime. Use the qualified image for this release.

When explicitly enabled in production, self-registration creates a Viewer account with read access and workspace CSV export for catalog and store data by default; this is not an appropriate default exposure for confidential business data. Viewer write and report grants are configurable; self-registration never grants administrator access. Configure registration policy and access to data before any public deployment. Review current dependency and base-image advisories, backup and restore procedures, TLS and operational requirements for your environment. Password recovery requires a configured mail sender, application URL and mail delivery service; the demo does not provide production email delivery.

For complete independent installation, see the [self-hosting guide](docs/DEPLOYMENT.md). Production uses an explicit host allowlist, disables signup by default, requires 12-character account passwords, anonymizes imported sample contacts and enables throttling and security headers.

## License and sample data attribution

The application source code is licensed under the [MIT License](LICENSE). Third-party materials remain subject to their respective licenses.

The sample data originates from the [Chinook Database](https://github.com/lerocha/chinook-database). See [third-party notices](THIRD_PARTY_NOTICES.md) for its upstream license.
