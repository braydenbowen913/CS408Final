# Nexus — Checkpoint 7

Ruby on Rails 7.2 personal productivity workspace for CS408. The final application brings together private notes, fitness tracking, finances, measurable goals, dashboard charts, global search, and account settings. Checkpoint 7 completes profile editing, refines navigation/mobile layouts, fixes setup/deployment edge cases, and adds browser workflows and isolated script checks. Optional extra features, uploads, S3, and HTTPS remain outside the agreed scope.

## Final application (Checkpoint 7)

- Choose **Account** to edit your username/email or optionally change your password. Your current password is required for every save; blank new-password fields preserve the existing password.
- Navigation highlights the current module. Core pages are checked at desktop and narrow mobile widths; browser tests verify both dashboard charts initialize.
- No new migration or production gem is needed. Chrome/Capybara/Selenium are used only for system tests; deployments exclude development/test gems.
- Root-mode local startup and first-deployment backup handling are corrected. Production logs use `info` level to avoid SQL debug logging of private record contents and literal searches.

See [Checkpoint 7 requirements and validation](docs/checkpoint-7-deliverable.md) and [final EC2 update/reboot/recovery instructions](docs/checkpoint-7-ec2-update.md).

Final verification: **75 model/integration tests (996 assertions)** and **3 Chrome system tests (57 assertions)** passed, along with script checks, eager loading, and production checks before/after a real EC2 reboot. See the [final deployment record](docs/checkpoint-7-deployment.md) and [desktop/mobile browser evidence](docs/checkpoint-7-deliverable.md#browser-evidence).

With your local test database configured, run `bundle exec rails test`, `bundle exec rails test:system` (Chrome required), `bundle exec rails zeitwerk:check`, and `sudo bash test/scripts/deployment_test.sh`. The script checks use mocked system/network commands and temporary paths.

## Global search and deployment (Checkpoint 6)

Choose **Search** in the header to search your notes, folders/categories, workouts, exercises, financial accounts, transactions/categories, and goals at `/search`. Combine a literal case-insensitive text query with a content-type filter; results are paginated at 20 items and link to the matching records. A blank query browses recent workspace items. All results belong only to the signed-in user.

Notes search with folder/category filters remains at `/notes/search`. Existing `/search` bookmarks with those filters redirect there. No new gems, migrations, or asset build are required.

See [Checkpoint 6 requirements and validation](docs/checkpoint-6-deliverable.md) and [EC2 update, reboot, and recovery instructions](docs/checkpoint-6-ec2-update.md). The deployment helper now creates restricted database/source backups before changing server source.

## Goals and integrated dashboard (Checkpoint 5)

- `/goals`: create, view, edit, and delete measurable goals in fitness, financial, academic, or personal categories. Enter starting/current/target values, a unit, and an optional deadline. Values support two decimal places and increasing or decreasing targets. Update current values manually.
- Progress measures distance from start toward target, bounded to 0–100%. Reaching or passing the target completes a goal; moving back reopens it. Incomplete goals past their deadline show **Overdue**.
- `/dashboard`: recent notes, recent workouts and monthly workout count, current-month finance totals and total balance, and goal progress/completion summaries. Charts show eight weeks of workout frequency and six months of spending. Expand each chart's data table for exact values.
- Goals, widgets, and chart data belong only to the signed-in user. Chart.js 4.4.8 is loaded from jsDelivr and requires browser internet access; data tables work without JavaScript or CDN access.

Run `bundle exec rails db:prepare` and restart Rails when upgrading; migration `20261115000000` adds goals without changing existing records. No new gems or asset build are required. See [Checkpoint 5 requirements and validation](docs/checkpoint-5-deliverable.md).

**Update your existing EC2 deployment:** follow [Checkpoint 6 EC2 update instructions](docs/checkpoint-6-ec2-update.md), including Windows PowerShell packaging/upload, production migration/restart commands, backup, verification, and recovery.

## Finance tracking (Checkpoint 4)

Choose **Finances** in the header or **Track finances** on the dashboard:

- `/finances`: total account balance, current-month income/expenses/net, account balances, and recent transactions.
- `/financial_accounts`: create accounts with a name, type, and opening balance. View, edit, or delete accounts and view their recent transactions.
- `/transactions`: create, view, edit, and delete income/expense transactions. Combine account/category filters with inclusive start/end dates; history is paginated at 20 transactions.
- `/transaction_categories`: create, rename, and delete finance categories, separately from note categories.

Amounts are in **USD**, with at most two decimal places. Current balance is calculated as **opening balance + income - expenses**. Negative opening balances represent debt. Editing or deleting a transaction, or moving it between accounts, immediately changes the calculated balances. Balances include all recorded dates; monthly summaries use the current calendar month.

Deleting a category keeps its transactions as uncategorized. Deleting an account permanently removes its transactions, as explained beside its delete button. All finance routes require login and restrict records, assignments, and filters to the signed-in user.

Run `bundle exec rails db:prepare` and restart Rails when upgrading an existing installation. The migration adds finance tables and preserves existing data. Startup and deployment scripts already prepare the database. See [Checkpoint 4 requirements, validation, and browser checklist](docs/checkpoint-4-deliverable.md).


## Fitness tracking (Checkpoint 3)

Choose **Fitness** in the header or **Track workouts** on the dashboard:

- `/exercises`: create your personal exercise library with a name, muscle group, and description. Edit or delete unused exercises; exercises referenced by a workout are protected to preserve history.
- `/workouts/new`: record a name, date, optional notes, and one or more exercises. Use **Add exercise** and **Add set** to extend the form without saving. Record positive whole-number reps and weight in **kilograms**, up to two decimal places; use 0 for bodyweight.
- `/workouts`: browse workouts by date (20 per page), or select an exercise to see just its recorded sets across workouts.
- `/workouts/:id`: view, edit, or permanently delete a workout. Check **Remove** beside a set or exercise in the editor, then save to remove it. Workouts need at least one exercise with a recorded set.

All fitness routes require login. Workouts and exercises belong to the signed-in user; nested records are restricted to their parent workout, and another user's exercise cannot be assigned. Workout and set changes save together. Adding form rows preserves draft values; save explicitly before leaving the page.

The additive migration creates `exercises`, `workouts`, `workout_exercises`, and `exercise_sets`. Run `bundle exec rails db:prepare` before restarting an existing installation; startup and deployment scripts already do this.

**Updating your existing EC2 instance:** follow [Checkpoint 6 EC2 update commands](docs/checkpoint-6-ec2-update.md) for validation, database/source backup, Ubuntu/WSL deployment or Windows PowerShell upload, production migrations, restart, verification, and recovery. No new server setup is needed. See [Checkpoint 3 requirements and evidence](docs/checkpoint-3-deliverable.md).

## Start from a fresh clone

Supported automated environment: **Ubuntu 24.04 LTS**, including Ubuntu 24.04 in WSL. Use a normal user with sudo access and internet access to Ubuntu packages and RubyGems:

```bash
git clone <YOUR-REPOSITORY-URL>
cd CS408Final
chmod +x start.sh
./start.sh
```

The script installs Ruby, Bundler 2.5.22, PostgreSQL, and build dependencies; starts PostgreSQL; creates a local database role matching your login using peer authentication; installs gems; prepares the development database; and starts Rails at **http://localhost:3000**. Repeated runs preserve accounts. Stop Rails with Ctrl+C. Use `PORT=3001 ./start.sh` to change the port.

Bootstrap 5.3.3 is loaded from jsDelivr with an integrity check; browser internet access is required for Bootstrap styles. Forms and navigation use ordinary server-rendered HTML and require no JavaScript build.

Register at `/signup` with a username, email, and matching password of 12–72 characters. Registration opens `/dashboard`. Log out in the header, then log back in at `/login`. Only signed-in users can access the dashboard, which displays their own account details. Passwords use bcrypt hashes; sessions reset on login/logout and Rails protects forms against CSRF.

## Notes and search (Checkpoint 2)

After logging in, choose **Notes** in the header or **Open notes** on the dashboard:

- `/notes`: browse your notes, newest updated first, with folder/category filters and 20 notes per page.
- `/notes/new`: create a note with a required title, optional text, and optional folder and category.
- `/notes/:id`: read a note, open its editor, or expand the delete section to permanently remove it.
- `/notes/:id/edit`: edit and explicitly save; there is no autosave or rich-text/HTML editor.
- `/folders` and `/categories`: create and rename your flat organization lists. Deleting either keeps its notes and clears only that assignment.
- `/notes/search`: case-insensitive title/content search, optionally combined with folder and category filters. A blank query lists all your notes; `%` and `_` are treated literally. `/search` provides global workspace search.

Every notes, folder, category, and search route requires login. Lookups and results are scoped to the signed-in account, and notes cannot be assigned another user's folder or category. User-supplied text is escaped when rendered; note text and search terms are filtered from Rails parameter logs.

For an existing installation, install dependencies and run `bundle exec rails db:prepare` before restarting Rails. The new migration adds folders, categories, and notes without modifying existing accounts. `start.sh` and `deploy/deploy.sh` already prepare the database automatically. To deploy manually on EC2, upload the updated source and run the production database preparation command with `/etc/nexus.env` loaded, then `sudo systemctl restart nexus`.

The Checkpoint 2 tests cover note CRUD, invalid forms and retained drafts, owner-only access, forged assignments, HTML escaping, folder/category management, note preservation on group deletion, search/filter combinations, literal wildcards, and pagination.

Checkpoint 6 was validated in Ubuntu/WSL with Ruby 3.3.8 and PostgreSQL 18: **70 tests and 855 assertions passed**, along with eager loading and deployment-script syntax checks. See the [Checkpoint 6 deliverable](docs/checkpoint-6-deliverable.md) for implementation and deployment/reboot evidence.

## Manual setup and tests

Ruby **3.2 through 4.0**, PostgreSQL 16, and the dependencies installed by `start.sh` are required. If running Rails directly after using the script, set your local peer connection:

```bash
export PGUSER="$(id -un)"
export PGHOST=/var/run/postgresql
bundle exec rails db:create db:prepare
RAILS_ENV=test bundle exec rails db:create db:prepare
bundle exec rails test
bundle exec rails zeitwerk:check
for script in start.sh deploy/setup-ec2.sh deploy/deploy.sh; do bash -n "$script"; done
```

The suite tests account validation, password hashing, normalized/unique email, registration, invalid credentials, login/logout, private dashboard access, account isolation, CSRF, navigation, and health JSON. GitHub Actions runs these checks against PostgreSQL 16. No sample accounts or default passwords are created.

For an existing PostgreSQL server, use `PGHOST`, `PGPORT`, `PGUSER`, and `PGPASSWORD`, or `DATABASE_URL`. Development and test databases default to `nexus_development` and `nexus_test`; the local development role needs database creation permission for `db:prepare`. Use separate development and test databases. To use Windows directly, install compatible Ruby/PostgreSQL, set those environment variables, run `bundle install`, `bundle exec rails db:create db:prepare`, and `bundle exec rails server`.

## Server configuration script

The existing EC2 instance uses the configuration below. Checkpoint 6 includes updating it and verifying automatic startup after a real reboot; no new instance is created.

`deploy/setup-ec2.sh` supports Ubuntu 24.04 with the standard `ubuntu` user. It installs Ruby/Bundler, PostgreSQL, Git, Nginx and build dependencies; creates `/opt/nexus` and a local PostgreSQL production database owned by `ubuntu`; configures Nginx/Puma and systemd; and enables services at boot. PostgreSQL uses local peer authentication. Rails secrets are generated in root-readable `/etc/nexus.env` and preserved on repeat runs. The application first starts after code is deployed.

When ready to configure the existing server:

```bash
scp -i ~/keys/mykey.pem -r deploy ubuntu@<PUBLIC-IP>:~
ssh -i ~/keys/mykey.pem ubuntu@<PUBLIC-IP>
sudo bash deploy/setup-ec2.sh
```

The security group needs TCP 80 for web traffic and 22 from your IP for SSH. Puma binds to loopback, so port 3000 needs no public rule.

The existing `deploy/deploy.sh` helper requires Linux/WSL, local Ruby, PostgreSQL test access, OpenSSH, rsync and curl. It runs local tests and eager loading, stops writes, creates database/source backups, mirrors source (including deletion of remotely removed source files), installs server gems, prepares the production database, restarts Nexus, and checks `/api/health`:

```bash
./deploy/deploy.sh -h <PUBLIC-IP> -i ~/keys/mykey.pem
```

It preserves server gems, runtime files, and secrets. Do not run deployment until you intend to update the server. See the Checkpoint 6 deliverable for live deployment and reboot verification results. Optional Active Storage, S3, and HTTPS remain outside scope.
