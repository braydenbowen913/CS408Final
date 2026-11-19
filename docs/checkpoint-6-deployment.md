# Checkpoint 6 deployment and reboot verification

Deployed November 18, 2026 (America/Denver) to [Nexus on the existing EC2 instance](http://34.215.193.101). Scope includes the required Checkpoint 6 items through global search. Active Storage, S3, and HTTPS were excluded.

## Deployment checks

- Local full suite: **70 tests, 855 assertions, no failures/errors/skips**. Eager loading and deployment-script syntax passed.
- Source archive SHA-256 verified on EC2 before extraction:

  ```text
  180642d9b08ea7fc1378a8070a4a6a0d736aeed92302ff59b45fe62fdc1d4f22
  ```

- Application writes stopped for database/source backup, source update, and data-preservation verification.
- The new `deploy/backup-database.rb` utility successfully backed up the actual Rails production database; `pg_restore --list` validated the dump.
- Dependencies checked, `db:prepare` completed without schema changes, and production eager loading passed. All five existing migrations remain `up`, ending at `20261115000000`.
- All existing rows across 12 tables, including goals, matched the pre-deployment record snapshot both before and after production smoke checks.
- Nginx configuration passed; Nexus, Nginx, and PostgreSQL were active and enabled at boot. Puma listened at `127.0.0.1:3000`.
- The root-owned production environment file retained mode 600; its checksum was preserved across reboot. Secrets were not printed or included in source archives.

## Reboot evidence

Requested a real `systemctl reboot` after the deployment. No service was manually started after boot.

| Check | Result |
| --- | --- |
| Boot ID before | `18b6af25-c1fd-4834-9dae-5f639d5fb9d3` |
| Boot ID after | `322c5a8b-eddf-49c0-8613-2a67092b503f` |
| Nexus / Nginx / PostgreSQL | All active; all enabled |
| Nginx configuration | Passed |
| Puma binding | `127.0.0.1:3000` |
| Local and public `/api/health` | HTTP 200, `{"status":"ok"}` |
| Production environment checksum | Unchanged |
| Existing record hashes across 12 tables | Unchanged |

Production request checks passed before and after reboot: unauthenticated search redirects to login; login succeeds with CSRF protection enabled; dashboard renders; global search returns all nine record types; result links resolve; another user's matching note is absent; content-type filtering works; and legacy note-filter bookmarks reach the dedicated notes search. Temporary verification users and records were removed.

These request checks execute Rails in the production environment; the public health check also verifies the Nginx/Puma network path. Interactive browser appearance and chart canvas drawing were not inspected.

## Recovery artifacts

On EC2:

```text
/home/ubuntu/nexus-backups/20261119T005241Z-checkpoint-6
```

The UTC timestamp falls on November 18 in America/Denver. The directory contains `database.dump`, `source.tar.gz`, `records.json` (counts and row hashes), `boot-id-before`, and `environment.sha256`. Directory permissions are 700; files are 600. `/etc/nexus.env` was preserved. Use [the Checkpoint 6 recovery instructions](checkpoint-6-ec2-update.md) with this exact backup path if needed. No database rollback is required to revert Checkpoint 6 source.

The original supplied SSH key was preserved; the restricted temporary copy and remote verification scripts were removed after completion.
