# Rails Chinook Ransack

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](README.vi.md)

[![CI](https://github.com/dangkhoa2016/Rails-Chinook-Ransack/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/dangkhoa2016/Rails-Chinook-Ransack/actions/workflows/ci.yml)
![Ruby 3.4.13](https://img.shields.io/badge/Ruby-3.4.13-CC342D) ![Rails 8.1](https://img.shields.io/badge/Rails-8.1-CC0000) ![Ransack](https://img.shields.io/badge/Search-Ransack-606060) ![Hotwire](https://img.shields.io/badge/UI-Hotwire-606060) ![SQLite](https://img.shields.io/badge/Database-SQLite-003B57) [![MIT](https://img.shields.io/badge/License-MIT-blue)](LICENSE)

Chinook Management is a full-stack Ruby on Rails 8.1 application built around the Chinook sample database. It demonstrates relational search, reusable resource management, role-based access and responsive interfaces for a music catalog and store.

Explore data with Ransack and SQLite FTS5, manage records through a shared workspace, save filters, export CSV and perform transactional bulk operations. The project emphasizes Rails conventions, data integrity, automated testing and repeatable local and Docker setup.

![Workspace dashboard](screenshots/dashboard-light-en.png)

[Quick start](#quick-start) · [Features](#features) · [Technology stack](#technology-stack) · [Architecture](#application-architecture) · [Docker](#docker-and-production) · [Screenshot gallery](SCREENSHOTS.md)

## Documentation

[Documentation index](docs/README.md) · [Changelog](CHANGELOG.md) · [License notes](LICENSE-NOTES.md) · [Contributing](.github/CONTRIBUTING.md) · [Security](.github/SECURITY.md) · [Support](.github/SUPPORT.md)

## Quick start

Install Ruby 3.4.13 with Bundler, the SQLite 3.34+ CLI with FTS5 enabled, Node.js 22, and Yarn Classic 1.22. Install Git and a C compiler/build tools if your platform needs native gem compilation. Then clone the repository and run:

```bash
git clone https://github.com/dangkhoa2016/Rails-Chinook-Ransack.git
cd Rails-Chinook-Ransack
yarn install --frozen-lockfile
bin/setup
bin/dev
```

Open [http://localhost:3000](http://localhost:3000). For isolated local development only: on a new development database, `bin/setup` loads Chinook and creates these demo accounts:

| Role | Email | Password |
| --- | --- | --- |
| Admin | `admin@example.com` | `password123` |
| Read-only catalog user | `user@example.com` | `password123` |

1. Open **Albums**, search for an album, and filter by artist.
2. Open an album to see its tracks. **Back to results** restores your search, filters, sorting, and display mode.
3. Save the view to your account, share the filtered URL, or export the matching rows as CSV.
4. As an admin, select records to preview a bulk edit or deletion. After submitting, open **Activity log** to see the changes.

Use `bin/rails db:seed` to finish a previously interrupted demo import. To delete the development database and restore the original sample data, run `RAILS_ENV=development bin/rails db:reset` (destructive; local development only).

## Features

| Area | Capabilities |
| --- | --- |
| Catalog and store | Eleven resource groups with relational navigation and reusable table/card layouts |
| Search | Association filters, ranges, sorting, pagination and shareable filtered URLs |
| Data access | Track-name substring search using SQLite FTS5, relational indexes and unique playlist membership constraints |
| Workspace | Personal saved views, CSV exports and preserved search context when returning from details |
| Bulk operations | Explicit selection and preview for up to 50 records; transactional edits roll back on invalid changes; optional fields can be cleared; dependent deletions require preview and confirmation |
| Access and accountability | Devise authentication, Pundit policies, user and role management, administration metrics and a filterable activity log |
| Interface | Responsive Bootstrap and Hotwire UI in English and Vietnamese, with persistent light/dark mode |

![Albums in card mode](screenshots/albums-cards-light-en.png)

![Tracks in table mode](screenshots/tracks-table-light-en.png)

See the [screenshot gallery](SCREENSHOTS.md) for filters, bulk selection, dark mode and mobile views.

## Technology stack

| Layer | Technologies |
| --- | --- |
| Runtime and web | Ruby 3.4.13, Rails 8.1, Puma |
| Data and search | Active Record, SQLite, FTS5, Ransack, Pagy |
| Identity and access | Devise, Pundit |
| Interface | Hotwire (Turbo and Stimulus), Bootstrap 5, Bootstrap Icons, Choices |
| Frontend tooling | Importmap, Sprockets, Sass, PostCSS, Node.js 22, Yarn Classic 1.22 |
| Quality | Minitest, Capybara, Selenium, SimpleCov, RuboCop |
| Delivery | Docker, GitHub Actions |

See [Gemfile.lock](Gemfile.lock), [package.json](package.json) and [yarn.lock](yarn.lock) for dependency details.

## Application architecture

A conventional Rails MVC application with shared search definitions and resource views. Authentication and authorization apply across controllers; search and filtering requests use the reusable search pipeline.

```mermaid
flowchart TD
    B["Browser · Bootstrap / Hotwire / Stimulus"] --> C["Rails routes and controllers"]
    A["Devise / Pundit"] -.-> C
    C --> S["Search definitions and filter parser · Ransack"]
    C --> M["Active Record models and transactions"]
    S --> M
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
| [app/helpers](app/helpers), [app/views](app/views), [app/javascript](app/javascript) | Shared UI, forms and interactive behavior |
| [config](config), [db](db) | Runtime configuration, schema and sample data |
| [test](test) | Model, integration and browser tests |

Read-only [Active Record and Ransack examples](manual/README.md) are available for exploring the data model.

## Chinook sample dataset

Chinook represents a digital media store with artists, albums, tracks, playlists, customers, employees and invoices. The bundled seed data contains:

| Entity | Records |
| --- | ---: |
| Artists | 275 |
| Albums | 347 |
| Tracks | 3,503 |
| Genres | 25 |
| Media types | 5 |
| Playlists | 18 |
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
| Manage users, roles and permissions; view activity log | Yes | No | No |
| Reset sample data (explicit demo opt-in) | Yes | No | No |

Each user has one role. Administrator grants are protected; Viewer, Editor and custom roles can be configured with resource-specific create, update, delete, bulk update and bulk delete permissions. All signed-in roles retain shared read access, CSV export and personal saved views. Viewer defaults to read-only access; changing its write grants also changes access for future self-registered users. Permission keys are defined by the application, not arbitrary user input. The Administration menu provides user management, role editing and an effective-permission matrix. Account locking uses Devise's existing lock/unlock policy. Administrative changes cannot remove the last available administrator; failed sign-in lockouts remain time-limited. Production uses timed recovery unless `CHINOOK_MAILER_HOST` is configured alongside a real mail sender (`CHINOOK_MAILER_SENDER`) and delivery service. Changing a user's role or lock state invalidates their existing sessions and remember-me cookies.

Self-registration creates a Viewer (the stored role key remains `user`); the submitted role cannot grant administrator access. The accounts in Quick start are demo accounts, not production credentials. Never expose those credentials to the public internet.

The administrator activity log records filtered catalog searches and CSV exports (filter field names only), successful record changes, and administrative actions. User details show actions performed by or affecting that account. Plain browsing does not create audit events. Filter activity by actor, action and timestamp range to the second.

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

## Docker and production

Use Quick start for interactive development without a TLS proxy. Docker below evaluates the production runtime, not a one-command browser demo. For isolated local evaluation, build and start the production image with a named SQLite volume:

```bash
docker build -t rails-chinook .
export SECRET_KEY_BASE="$(openssl rand -hex 64)"
docker run --name rails-chinook --detach \
  --publish 127.0.0.1:3000:3000 \
  --env SECRET_KEY_BASE \
  --mount type=volume,source=chinook-data,target=/rails/storage \
  rails-chinook
```

Supply a stable `SECRET_KEY_BASE` from your deployment's secret store when recreating the container. Keep the `chinook-data` volume and back it up. The entrypoint prepares the database before Puma starts. The multi-stage image runs as a non-root user and excludes development/test dependencies.

Production redirects HTTP to HTTPS. Route browser traffic through a TLS-terminating reverse proxy that forwards `X-Forwarded-Proto: https` and can reach the bound host port. To check the local container directly, simulate the proxy header:

```bash
curl --fail --header 'X-Forwarded-Proto: https' http://127.0.0.1:3000/up
```

The default container is a single Puma process and uses the in-process async Action Cable adapter. Redis is not required. A multi-process or multi-host deployment would require a shared adapter and separate validation.

A fresh production database is empty by default. For an isolated local demo only, pass `--env CHINOOK_DEMO_SEED=1` to `docker run` when creating a new demo volume. Never use the published demo credentials in a publicly reachable deployment. If the isolated demo volume already exists, seed it explicitly:

```bash
docker exec --env CHINOOK_DEMO_SEED=1 rails-chinook ./bin/rails db:seed
```

Self-registration creates a regular account with read-only access to catalog and store records, not an admin account. Configure registration policy and access to data before any public deployment. Review dependency and base-image advisories, backups, TLS and operational requirements for your environment. Password recovery requires a configured mail sender, application URL and mail delivery service; the demo does not provide production email delivery.

## License and sample data attribution

The application source code is licensed under the [MIT License](LICENSE). Third-party materials remain subject to their respective licenses.

The sample data originates from the [Chinook Database](https://github.com/lerocha/chinook-database). See [third-party notices](THIRD_PARTY_NOTICES.md) for its upstream license.
