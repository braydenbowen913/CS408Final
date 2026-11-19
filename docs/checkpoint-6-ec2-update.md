# Checkpoint 6 EC2 update and verification

Use the existing Ubuntu instance, `/opt/nexus`, `nexus.service`, and `/etc/nexus.env`. Checkpoint 6 adds global search and improves deployment backup automation. There are no new gems, migrations, asset builds, environment variables, or security group changes. Keep existing data and secrets. Active Storage, S3, and HTTPS are outside this checkpoint's agreed scope.

Checkpoint 6 was deployed and verified through a real reboot on November 18, 2026. See [the deployment record](checkpoint-6-deployment.md) for the exact backup directory and verification results. These instructions remain available for future updates and recovery.

## Validate and deploy from Ubuntu/WSL

With local PostgreSQL and your local test connection configured, from the project root:

```bash
bundle install
RAILS_ENV=test bundle exec rails db:create db:prepare
bundle exec rails test
bundle exec rails zeitwerk:check
chmod +x deploy/deploy.sh
./deploy/deploy.sh -h 34.215.193.101 -i ~/keys/login.pem
```

The helper tests locally, uploads the backup utility, stops writes, backs up the actual production database and source under `~/nexus-backups/<UTC timestamp>`, validates the dump, updates source, runs database preparation/eager loading, restarts Nexus, and checks health. Keep its printed backup path. Only run one deployment method.

## Windows PowerShell alternative

First complete local tests in Ubuntu/WSL or CI. From the updated project root, replace the address if it changed:

```powershell
$ec2Key = 'C:\Users\brayd\Desktop\CS408\login.pem'
$ec2HostName = 'ubuntu@34.215.193.101'
$sourceArchive = Join-Path $env:TEMP 'nexus-checkpoint-6.tar.gz'
tar --exclude=.git --exclude=.bundle --exclude=vendor --exclude=tmp --exclude=log --exclude=storage --exclude=.aws --exclude=.codex --exclude=.agents --exclude=.env* --exclude=keys --exclude=secrets --exclude=*.pem --exclude=*.key --exclude=ubuntu@* -czf $sourceArchive .
if ($LASTEXITCODE -ne 0) { throw 'Packaging failed' }
scp -i $ec2Key $sourceArchive "${ec2HostName}:~/nexus-checkpoint-6.tar.gz"
if ($LASTEXITCODE -ne 0) { throw 'Source upload failed' }
scp -i $ec2Key deploy/backup-database.rb "${ec2HostName}:~/nexus-backup-database.rb"
if ($LASTEXITCODE -ne 0) { throw 'Backup utility upload failed' }
ssh -i $ec2Key $ec2HostName
```

If Windows OpenSSH rejects the key because of its permissions, use a temporary key copy accessible only to your Windows account; delete that copy afterward. Keep private keys outside source archives.

On EC2:

```bash
set -euo pipefail
cd /opt/nexus
test -f /etc/nexus.env
test -s "$HOME/nexus-checkpoint-6.tar.gz"
backup_dir="$HOME/nexus-backups/$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$backup_dir"
chmod 700 "$backup_dir"
sudo systemctl stop nexus
trap 'sudo systemctl start nexus' EXIT
sudo bash -c 'set -a; source /etc/nexus.env; set +a; export RAILS_ENV=production NEXUS_DATABASE_BACKUP="$1/database.dump"; umask 077; cd /opt/nexus; exec runuser -u ubuntu --preserve-environment -- /usr/bin/bundle exec rails runner /home/ubuntu/nexus-backup-database.rb' bash "$backup_dir"
pg_restore --list "$backup_dir/database.dump" >/dev/null
tar --exclude=./vendor --exclude=./log --exclude=./tmp --exclude=./.git -czf "$backup_dir/source.tar.gz" -C /opt/nexus .
chmod 600 "$backup_dir/source.tar.gz"
printf 'Backup saved in %s\n' "$backup_dir"
trap - EXIT
tar -xzf "$HOME/nexus-checkpoint-6.tar.gz" -C /opt/nexus
bundle config set --local path vendor/bundle
bundle install
mkdir -p log tmp/pids
sudo bash -c 'set -a; source /etc/nexus.env; set +a; export RAILS_ENV=production; cd /opt/nexus; exec runuser -u ubuntu --preserve-environment -- /usr/bin/bundle exec rails db:prepare'
sudo bash -c 'set -a; source /etc/nexus.env; set +a; export RAILS_ENV=production; cd /opt/nexus; exec runuser -u ubuntu --preserve-environment -- /usr/bin/bundle exec rails zeitwerk:check'
sudo systemctl restart nexus
sudo systemctl is-active nexus
curl --fail --retry 10 --retry-connrefused --retry-delay 2 http://127.0.0.1/api/health
```

Stop and inspect any failure. After backup, failures during source update can leave Nexus stopped; use the printed backup to recover. `db:prepare` should leave the five existing migrations unchanged, ending at `20261115000000`.

## Startup, secrets, and reboot verification

On EC2:

```bash
sudo nginx -t
sudo systemctl is-enabled nexus nginx postgresql
sudo systemctl is-active nexus nginx postgresql
sudo stat -c '%a %U %G' /etc/nexus.env
ss -ltn '( sport = :3000 )'
cat /proc/sys/kernel/random/boot_id
sudo systemctl reboot
```

The environment file should show `600 root root`; Puma should listen on `127.0.0.1:3000`. All three services should be enabled. Reboot closes SSH. Wait for the instance to return, then reconnect using the same key/address:

```bash
cat /proc/sys/kernel/random/boot_id
sudo systemctl is-active nexus nginx postgresql
sudo systemctl is-enabled nexus nginx postgresql
curl --fail http://127.0.0.1/api/health
```

The boot ID must change and the app must become healthy without manually starting any service. Verify `http://34.215.193.101/api/health` from your laptop as well. A reboot preserves the current public address; a stop/start may assign another address unless an Elastic IP is used.

## Application checklist

1. Sign in and verify existing notes, workouts, finances, and goals remain.
2. Choose **Search**. Search for text from a note, workout/exercise, financial account/transaction, and goal. Follow each result link.
3. Filter by content type, try a blank query, paginate, and clear filters. Search `%` or `_` to check literal matching.
4. Use **Search notes by folder or category** and confirm the existing notes filters still work.
5. Log in as a second user; confirm the first user's results are absent. Repeat key searches after the reboot.

For troubleshooting:

```bash
sudo journalctl -u nexus -n 100 --no-pager
sudo systemctl status nexus nginx postgresql --no-pager
```

## Recovery

Replace the backup path with the exact directory printed during deployment:

```bash
set -euo pipefail
backup_dir="$HOME/nexus-backups/REPLACE-WITH-TIMESTAMP"
test -s "$backup_dir/source.tar.gz"
sudo systemctl stop nexus
tar -xzf "$backup_dir/source.tar.gz" -C /opt/nexus
cd /opt/nexus
bundle install
sudo systemctl restart nexus
curl --fail --retry 10 --retry-connrefused --retry-delay 2 http://127.0.0.1/api/health
```

Checkpoint 6 has no schema change, so code recovery needs no database rollback. Restoring old source restores the old routes; extra unused search files can remain. Keep the production database and `/etc/nexus.env`. Restore a database dump only as a separate, deliberate recovery action because it discards changes made after the backup.
