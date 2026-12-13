# Testing and continuous integration

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](TESTING.vi.md)

[Documentation index](README.md)

The test suite uses Minitest, Rails integration tests, Capybara, Selenium and SimpleCov. It exercises associations and validation, relational filters, CSV export, authorization, session invalidation, bulk transaction rollback, audit filters and responsive workspace flows.

Reporting tests cover revenue reconciliation, period and dimension filters, access grants, full CSV exports, pagination, drill-down, visible-tab chart rendering and responsive table overflow. Account tests cover successful activity events and accessible registration validation. See the [project README](../README.md#testing-and-code-quality) for the test commands and coverage scope.

Related-detail integration tests exercise seven associations, scoped View All links, HTML and Turbo Stream pagination, full-page Turbo form redirects, overflow handling, JSON responses and empty collections. Browser tests verify native Turbo Stream events and preservation of surrounding detail content while moving between pages.

## Run locally

```bash
bundle exec rubocop
bin/rails test
yarn build:css
CHINOOK_SYSTEM_TEST=1 bin/rails test:system
```

For application line and branch coverage in one run:

```bash
COVERAGE=1 CHINOOK_SYSTEM_TEST=1 SKIP_CSS_BUILD=1 PARALLEL_WORKERS=1 bin/rails test "test/**/*_test.rb"
```

Use Chrome or Chromium and set `CHROME_BIN` if needed. Inspect `coverage/index.html` locally. Browser tests use isolated fixtures, not a live database.

## CI contract

[CI](../.github/workflows/ci.yml) installs locked Ruby and frontend dependencies, runs RuboCop, builds CSS and executes the Rails/browser suite. The configured coverage threshold is 100% application line coverage, not 100% branch coverage. A successful test run is not a substitute for authenticated HTTPS deployment testing or a complete security assessment.
