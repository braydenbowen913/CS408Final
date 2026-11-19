# Checkpoint 6 — EC2, Deployment Automation, and Global Search

Scope: all required Checkpoint 6 items through **Global search implemented** in [the project specification](CS408%20Project%20Specification.pdf). Active Storage, S3, and HTTPS are excluded as requested.

| Requirement | Implementation and verification |
| --- | --- |
| Rails application deployed | Existing Ubuntu EC2 installation at `/opt/nexus`, updated using a source/database backup and production checks. Deployment results are recorded in the deployment record below. |
| Nginx and Puma configured | Nginx proxies HTTP to Puma at `127.0.0.1:3000`; the repository includes both configurations. Live Nginx syntax and Puma binding were checked. |
| Production database configured | PostgreSQL production database uses the existing service environment and local peer authentication. This checkpoint needs no new migration or gem. |
| Automatic application startup | `nexus.service` runs Rails as `ubuntu`, reads `/etc/nexus.env`, and restarts on failure. Nexus, Nginx, and PostgreSQL are enabled at boot. |
| Application tested after EC2 restart | A real instance reboot and post-boot health, service, data-preservation, and application checks are part of the deployment verification. |
| Environment variables and secrets secured | Root-owned `/etc/nexus.env` has mode 600; secrets remain outside source control and source archives. Deployment uses a temporary restricted copy of the supplied SSH key. |
| Global search implemented | `/search` searches nine owner-scoped record types, supports a content-type filter, and combines results in one paginated list with links to the corresponding records. |

## Global search behavior

Choose **Search** in the header. Search is case-insensitive and matches literal text, including `%`, `_`, backslashes, and SQL punctuation. Notes match titles and content; workouts match names and notes; exercises match names, descriptions, and muscle groups; accounts match names and account types; transactions match descriptions and income/expense type; goals match titles, descriptions, categories, and units. Folder, note-category, and transaction-category names are also searchable.

Results are ordered by most recently updated, with stable type/ID tie-breakers, 20 per page. Query and type filters survive pagination. A blank query browses recent workspace items. Search terms are limited to 200 characters; invalid types and oversized queries display an error. Result titles and excerpts are escaped HTML. Every query branch uses the signed-in user's association; an owner ID supplied in the request cannot expand the results.

`/notes/search` retains the existing notes search with folder/category filters. Existing `/search` bookmarks with a folder/category filter redirect there, preserving their filters. Search remains read-only and requires login.

The [WorkspaceSearch model](../app/models/workspace_search.rb) builds a union of fixed, owner-scoped relations, quotes query values through Active Record, and limits text excerpts before returning results. The [controller](../app/controllers/search_controller.rb), [view](../app/views/search/index.html.erb), and [helper](../app/helpers/search_helper.rb) handle the form, pagination, and links.

## Deployment automation

The existing [deploy helper](../deploy/deploy.sh) now runs tests and eager loading before deployment, stops application writes, backs up the database and source outside `/opt/nexus`, validates the dump, then synchronizes source, prepares the production database, checks eager loading, restarts Nexus, and checks public health. Runtime directories and secrets remain excluded from synchronization.

[backup-database.rb](../deploy/backup-database.rb) resolves the actual Rails production connection and passes credentials to `pg_dump` through environment variables rather than printing them or placing them in command arguments. Backups have restricted permissions. If backup fails before source changes, the old service restarts. If updating fails after backup, the helper reports that the service may remain stopped and identifies the backup for recovery; it does not automatically restore a database and risk losing newer data.

See [Checkpoint 6 EC2 update instructions](checkpoint-6-ec2-update.md) for Windows/PowerShell deployment, Linux/WSL deployment, reboot verification, and recovery.

## Validation

Verified locally in Ubuntu/WSL with Ruby 3.3.8, Rails 7.2.4, and PostgreSQL 18:

- Full suite: **70 tests, 855 assertions, 0 failures, 0 errors, 0 skips**.
- Rails eager loading: passed.
- Bash syntax for startup, EC2 setup, and deployment scripts: passed.
- Ruby syntax for the database backup utility: passed.
- `git diff --check`: passed.

Tests cover search across every record type, owner isolation, detail text, type filters, literal wildcards/backslashes, injection-like strings, stable pagination, blank searches, invalid inputs, HTML escaping, authentication, and legacy notes-search bookmarks. The existing Checkpoints 1–5 suite also runs.

Deployed to EC2 on November 18, 2026 (America/Denver). Production request checks passed before and after a real reboot. Nexus, Nginx, and PostgreSQL started automatically; public health returned HTTP 200; the environment-file checksum and all 12 pre-existing data tables matched their saved snapshots. See [the deployment and reboot record](checkpoint-6-deployment.md) for evidence and backup location. Remote CI and interactive visual browser checks were not run.
