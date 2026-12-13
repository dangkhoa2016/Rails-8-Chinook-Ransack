# Reports & Analytics

> 🌐 Language / Ngôn ngữ: **English** | [Tiếng Việt](REPORTS.vi.md)

[Documentation index](README.md)

Reports provide read-only analysis of the current Chinook database. The administration area can grant business report access and CSV export independently through the existing role editor. Administration analytics are administrator-only.

| Page | Analysis |
| --- | --- |
| Overview | Invoice and item revenue, reconciliation, customer and unit counts, revenue trend, country and genre summaries |
| Sales | Invoice counts over time, billing locations and item revenue by artist, album and genre |
| Customers | Spending, purchase frequency, customer geography and first purchases |
| Music | Catalog composition, track/artist/album/genre sales, unsold tracks, prices, duration and playlists |
| Employees | Sales attributed to currently assigned customers, team structure and job titles |
| Administration | Account status, effective permissions, registrations, role distribution and audit activity |

## Filters and definitions

- Choose all available dates, the latest recorded invoice or activity year, or an inclusive custom date range. Group by day, month, quarter or year. Date ranges use the application time zone (UTC by default).
- Billing country filters invoice-based statistics; the Music report also accepts a genre filter. Current catalog, customer, assignment and account snapshots are explicitly distinguished from transaction and activity measures. A customer without purchases in scope is not necessarily inactive outside that scope.
- Invoice revenue is the sum of stored invoice totals. Item revenue is the sum of unit price multiplied by quantity. Their difference is reported without rewriting accounting records. Dollar formatting follows the sample application's convention; no currency conversion is performed.
- First purchase uses the earliest recorded invoice for a customer. Employee attribution uses current customer assignments, not historical employee sales events. No streaming, profit or listening-time metrics are inferred.
- Each report presents responsive metric cards and individual chart tabs. Charts show at most 10 categorical groups or the latest 120 time periods; a doughnut chart with more than 10 groups becomes a bar chart. Tables paginate 20 rows in memory after the report query computes its results. Metric and table-row links open scoped detail tables in a new tab; source-record links are provided where available. Turbo Frames paginate each table independently without rebuilding the charts or resetting other tabs. CSV contains all matching groups and metrics, independently of pagination.

## Access and implementation

The [report policy](../app/policies/report_policy.rb) checks report grants and required source-resource read access. CSV additionally requires the report export grant. Business report grants are opt-in for non-administrators. The migration adds permission records to existing installations; it does not grant new access to existing non-administrator roles.

[Report filters and queries](../app/queries/reports) use allowlisted grouping, bound filter values and Active Record aggregates. Chart.js is installed through the locked Yarn dependencies and built locally with the existing frontend assets. Stimulus initializes charts when their tabs become visible (browser rendering only, not deferred database queries) and manages their lifecycle across Turbo navigation and theme changes. Reports require no new database tables, cache service or scheduled jobs.

Explicit valid filter submissions and CSV exports are recorded in the activity log with filter names, not submitted filter values. Successful sign-ins, sign-outs, registrations and profile changes also contribute to administration activity. The registrations chart, details and CSV count recorded self-registration events by event date, not administrator-created or demo accounts; earlier unrecorded registrations are not included. Profile events retain changed field names only; password changes are recorded as the field name password. Ordinary browsing, tab switches and Turbo Frame pagination do not create report audit events. Empty activity tabs explain the selected period and link to the activity log. Text cells that could be interpreted as spreadsheet formulas are escaped. Invalid filters produce no report data.
