#!/usr/bin/env bash
set -euo pipefail
usage() { echo "Usage: $0 -h PUBLIC-IP [-i SSH-KEY]" >&2; exit 1; }
HOST=""
KEY=""
while getopts ':h:i:' option; do
    case "$option" in
        h) HOST="$OPTARG" ;;
        i) KEY="$OPTARG" ;;
        *) usage ;;
    esac
done
shift "$((OPTIND - 1))"
[[ $# -eq 0 && -n "$HOST" ]] || usage
[[ "$HOST" =~ ^[a-zA-Z0-9][a-zA-Z0-9.-]*$ ]] || { echo "ERROR: Invalid host." >&2; exit 1; }
for tool in ruby bundle ssh scp rsync curl; do
    command -v "$tool" >/dev/null 2>&1 || { echo "ERROR: Missing $tool; see README.md." >&2; exit 1; }
done
cd "$(dirname "${BASH_SOURCE[0]}")/.."
SSH_OPTS=(-o StrictHostKeyChecking=accept-new -o ConnectTimeout=15)
if [[ -n "$KEY" ]]; then
    [[ -f "$KEY" ]] || { echo "ERROR: SSH key not found: $KEY" >&2; exit 1; }
    SSH_OPTS+=(-i "$KEY")
fi
TARGET="ubuntu@$HOST"
echo "Installing local dependencies and running tests..."
bundle config set --local path vendor/bundle
bundle install
RAILS_ENV=test bundle exec rails db:create db:prepare
bundle exec rails test
bundle exec rails zeitwerk:check
printf -v SSH_COMMAND '%q ' ssh "${SSH_OPTS[@]}"
echo "Backing up the running deployment before changing source..."
scp "${SSH_OPTS[@]}" deploy/backup-database.rb "$TARGET:nexus-backup-database.rb"
ssh "${SSH_OPTS[@]}" "$TARGET" 'bash -se' <<'BACKUP'
set -euo pipefail
cd /opt/nexus
if [[ ! -f config/application.rb ]]; then
    # A freshly prepared server has no prior application and an empty local DB.
    # Refuse to skip a backup if it already contains data or uses an external DB.
    if sudo grep -q '^DATABASE_URL=' /etc/nexus.env || [[ "$(sudo -u postgres psql -d nexus_production -Atc "SELECT count(*) FROM pg_tables WHERE schemaname='public'")" != 0 ]]; then
        echo "ERROR: No prior application source, but the database needs a manual backup before first deployment." >&2
        exit 1
    fi
    echo "First deployment: no previous application or populated database to back up."
    exit 0
fi
backup_dir="$HOME/nexus-backups/$(date -u +%Y%m%dT%H%M%SZ)"
mkdir -p "$backup_dir"
chmod 700 "$backup_dir"
sudo systemctl stop nexus
# If backup fails before source changes, bring the existing version back online.
trap 'sudo systemctl start nexus' EXIT
sudo bash -c 'set -a; source /etc/nexus.env; set +a; export RAILS_ENV=production NEXUS_DATABASE_BACKUP="$1/database.dump"; umask 077; cd /opt/nexus; exec runuser -u ubuntu --preserve-environment -- /usr/bin/bundle exec rails runner /home/ubuntu/nexus-backup-database.rb' bash "$backup_dir"
pg_restore --list "$backup_dir/database.dump" >/dev/null
tar --exclude=./vendor --exclude=./log --exclude=./tmp --exclude=./.git -czf "$backup_dir/source.tar.gz" -C /opt/nexus .
chmod 600 "$backup_dir/source.tar.gz"
printf 'Backup saved in %s\n' "$backup_dir"
trap - EXIT
BACKUP
trap 'echo "ERROR: Deployment interrupted after backup. Nexus may be stopped; recover using the backup path printed above." >&2' ERR
echo "Copying source to $TARGET:/opt/nexus..."
rsync -az --delete \
    --exclude='.git/' --exclude='.bundle/' --exclude='vendor/' \
    --exclude='log/' --exclude='tmp/' --exclude='storage/' \
    --exclude='.env*' --exclude='.aws/' --exclude='keys/' \
    --exclude='.codex/' --exclude='.agents/' --exclude='ubuntu@*/' \
    --exclude='*.pem' --exclude='*.key' --exclude='secrets/' \
    -e "$SSH_COMMAND" ./ "$TARGET:/opt/nexus/"
ssh "${SSH_OPTS[@]}" "$TARGET" 'bash -se' <<'REMOTE'
set -euo pipefail
cd /opt/nexus
bundle config set --local path vendor/bundle
bundle config set --local without 'development test'
bundle install
mkdir -p log tmp/pids
# Load the root-readable service environment only for database preparation.
sudo bash -c 'set -a; source /etc/nexus.env; set +a; export RAILS_ENV=production; cd /opt/nexus; exec runuser -u ubuntu --preserve-environment -- /usr/bin/bundle exec rails db:prepare'
sudo bash -c 'set -a; source /etc/nexus.env; set +a; export RAILS_ENV=production; cd /opt/nexus; exec runuser -u ubuntu --preserve-environment -- /usr/bin/bundle exec rails zeitwerk:check'
sudo systemctl restart nexus
sudo systemctl is-active --quiet nexus
REMOTE
echo "Waiting for the health endpoint..."
for attempt in {1..15}; do
    if curl --fail --silent --show-error --connect-timeout 5 --max-time 10 "http://$HOST/api/health"; then
        printf '\nDeployed. Open http://%s/\n' "$HOST"
        exit 0
    fi
    sleep 2
done
echo "ERROR: Health check failed. Check inbound port 80 and sudo journalctl -u nexus -n 50 on EC2." >&2
exit 1
