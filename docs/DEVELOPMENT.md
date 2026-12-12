# Local development

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](DEVELOPMENT.vi.md)

[Documentation index](README.md)

## Setup

Use Ruby 3.4.13, Bundler, SQLite with FTS5, Node.js 26 and Yarn Classic 1.22. Follow the [quick start](../README.md#quick-start).

Supply your private administrator seed variables as described in Quick start before setup; there are no default credentials.

```bash
yarn install --frozen-lockfile
bin/setup
unset ADMIN_EMAIL ADMIN_PASSWORD USER_EMAIL USER_PASSWORD
bin/dev
```

Run database migrations with `bin/rails db:migrate`. Use `bin/rails console` for read-only experiments described in the [manual](../manual/README.md). The default development database is local; do not point development or test at production data.

## Changes

Keep controller authorization, search allowlists, transaction boundaries and database constraints intact. Update English and Vietnamese UI translations together. Add focused model, integration or browser tests when behavior changes; see [testing](TESTING.md).

The original demo dataset is bundled in [db/data/](../db/data/). Use the supported seed/reset workflow only on disposable sample data. Never commit database files, environment secrets, master keys or generated logs.

For contributions, follow the [contribution guide](../.github/CONTRIBUTING.md).
