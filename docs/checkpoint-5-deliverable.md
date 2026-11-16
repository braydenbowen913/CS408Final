# Checkpoint 5 — Goals, Dashboard, Integration, and Visualization

Scope: the six Checkpoint 5 requirements in [the project specification](CS408%20Project%20Specification.pdf).

| Requirement | Implementation |
| --- | --- |
| Goal creation, editing, and deletion | `/goals` lists 20 goals per page; new/detail/edit forms support title, description, category, start/current/target values, unit, and optional deadline. Expandable permanent deletion. Header and dashboard navigation. |
| Goal progress calculations | `(current - starting) / (target - starting) * 100`, clamped to 0–100 and displayed to one decimal place. Increasing and decreasing targets supported. Equal start/target rejected. Completion derived on save; moving back reopens the goal. |
| Notes, fitness, and finance dashboard widgets | Five most recently updated notes; five most recent workouts plus current-month count; total balance and current-month income/expenses/net. Each links to the underlying module or creation form. |
| Goal dashboard widget | Four goals, incomplete first with earliest deadlines first; progress bars, status, units, and deadline. Completed count covers all goals. |
| At least one fitness and one finance chart | Chart.js bar charts for eight weeks of workout frequency and six calendar months of expense totals. Missing periods are zero-filled. Hover tooltips and expandable HTML data tables. |
| Improved Bootstrap styling | Responsive two-column widget and goal grids, workspace banner, coordinated buttons and progress bars, card spacing/shadows, focus outlines, and empty states. |

Goal categories are fitness, financial, academic, and personal. Values are manually maintained, support negatives and two decimal places, and are bounded below one trillion in magnitude. Goals do not automatically change when a workout or transaction is added. Units are user-defined. An unfinished goal is capped at 99.9% for display so rounding cannot imply completion. Completion takes precedence over overdue status; deadlines are overdue only before the current date. A deadline is optional. Chart and summary dates use the application's calendar date, as existing finance summaries do.

Workout chart weeks start Monday and stop at today; future workouts are excluded from that chart. Recent workouts and current-month counts include all recorded dates in the month, consistent with finance's recorded-date behavior. Spending includes expense transactions only, across all the user's accounts, including recorded future dates in the current month. Income and opening balances are excluded from spending. Global search and file uploads remain later work.

All routes require login and all goal lookups, dashboard queries, aggregates, and chart data are scoped to `current_user`. Strong parameters exclude owner and completion fields. Text uses Rails escaping; chart payloads contain only date labels and numeric aggregates and use escaped JSON. Goal measurements are filtered from parameter logs. Database constraints require ownership, values, category, and a distinct target. Deleting a user deletes their goals.

The additive migration `20261115000000_create_goals.rb` creates only the `goals` table. No new gems or build tools are required. Chart.js 4.4.8 is loaded from jsDelivr; browser internet access is required to draw charts, and HTML data tables remain available without JavaScript/CDN access. Bootstrap already uses the same CDN.

## Validation

Verified locally in Ubuntu/WSL with Ruby 3.3.8, Rails 7.2.4, and PostgreSQL 18:

- Full Rails suite: **62 tests, 737 assertions, 0 failures, 0 errors, 0 skips**.
- Rails eager loading (`zeitwerk:check`): passed.
- Additive migration upgrade, rollback, and reapplication in a dedicated temporary test database: passed. An existing user, note, nested workout/set, financial account balance, and transaction were preserved; a new goal saved successfully afterward.
- Ruby syntax for the new/modified controllers, goal model, migration, and tests: passed.
- Bash syntax for the existing startup and deployment scripts: passed.
- PowerShell deployment command blocks: parsed successfully.
- `git diff --check`: passed.

Remote CI and interactive browser/canvas verification were not run. Checkpoint 5 was subsequently deployed to the existing EC2 instance, with production migration, data preservation, request workflow, and public health checks passing.

New model tests cover increasing/decreasing progress, bounds, completion/reopening, overdue deadlines, invalid numbers/precision/categories, and owner deletion. Integration tests cover CRUD, retained invalid drafts, forged owners/completion, every route's login requirement, ownership isolation, HTML escaping, pagination, empty dashboard/chart states, date boundaries, and finance/workout aggregates.

Run the full suite and eager loading check with the local database configured:

```bash
RAILS_ENV=test bundle exec rails db:prepare
bundle exec rails test
bundle exec rails zeitwerk:check
```

The EC2 guide includes an interactive browser checklist. Automated rendering tests do not verify canvas drawing or responsive appearance in a real browser.
