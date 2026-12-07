#!/usr/bin/env bash
# Test command orchestration with isolated paths and mocked system/network tools.
# No packages, real services, remote hosts, or production databases are changed.
set -euo pipefail
repo=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
scratch=$(mktemp -d /tmp/nexus-script-tests.XXXXXXXX)
trap '[[ "$scratch" == /tmp/nexus-script-tests.* ]] && rm -rf -- "$scratch"' EXIT
trap 'tail -n 25 "$scratch/start.out" "$scratch/setup.out" "$scratch/deploy.out" 2>/dev/null || true' ERR
mkdir -p "$scratch/bin" "$scratch/app/deploy" "$scratch/etc/systemd/system" "$scratch/etc/nginx/sites-available" "$scratch/etc/nginx/sites-enabled"
export MOCK_LOG="$scratch/commands.log" MOCK_STATE="$scratch"
export PATH="$scratch/bin:$PATH"
for command in apt-get gem bundle psql systemctl service chown rsync scp curl nginx; do
  cat > "$scratch/bin/$command" <<'STUB'
#!/usr/bin/env bash
set -euo pipefail
name=${0##*/}
printf '%s %s\n' "$name" "$*" >> "$MOCK_LOG"
if [[ "$name" == psql ]]; then
  if [[ "$*" == *"SELECT count(*) FROM pg_tables"* ]]; then echo "${MOCK_PSQL_TABLES:-0}"; else cat >/dev/null; fi
fi
if [[ "$name" == curl ]]; then printf '{"status":"ok"}'; fi
if [[ "$name" == bundle && "${MOCK_BUNDLE_FAIL:-0}" == 1 ]]; then exit 1; fi
if [[ "$name" == rsync && "${MOCK_RSYNC_FAIL:-0}" == 1 ]]; then exit 1; fi
STUB
done
cat > "$scratch/bin/id" <<'STUB'
#!/usr/bin/env bash
if [[ "${1:-}" == -un ]]; then echo nexus_script_test; fi
STUB
cat > "$scratch/bin/sudo" <<'STUB'
#!/usr/bin/env bash
printf 'sudo %s\n' "$*" >> "$MOCK_LOG"
if [[ "${1:-}" == -u ]]; then shift 2; fi
exec "$@"
STUB
cat > "$scratch/bin/runuser" <<'STUB'
#!/usr/bin/env bash
printf 'runuser %s\n' "$*" >> "$MOCK_LOG"
shift 3
exec "$@"
STUB
cat > "$scratch/bin/install" <<'STUB'
#!/usr/bin/env bash
args=()
while [[ $# -gt 0 ]]; do
  case "$1" in -o|-g) shift 2 ;; *) args+=("$1"); shift ;; esac
done
exec /usr/bin/install "${args[@]}"
STUB
cat > "$scratch/bin/ssh" <<'STUB'
#!/usr/bin/env bash
printf 'ssh %s\n' "$*" >> "$MOCK_LOG"
n=$(cat "$MOCK_STATE/ssh-count" 2>/dev/null || echo 0)
n=$((n + 1))
echo "$n" > "$MOCK_STATE/ssh-count"
cat > "$MOCK_STATE/remote-$n.sh"
bash -n "$MOCK_STATE/remote-$n.sh"
STUB
chmod +x "$scratch/bin/"*
sed 's|source /etc/os-release|ID=ubuntu; VERSION_ID=24.04|' "$repo/start.sh" > "$scratch/app/start.sh"
sed -e 's|source /etc/os-release|ID=ubuntu; VERSION_ID=24.04|' \
    -e "s|/etc/nexus.env|$scratch/etc/nexus.env|g" \
    -e "s|/etc/systemd/system|$scratch/etc/systemd/system|g" \
    -e "s|/etc/nginx|$scratch/etc/nginx|g" \
    -e "s|/opt/nexus|$scratch/opt/nexus|g" \
    "$repo/deploy/setup-ec2.sh" > "$scratch/app/deploy/setup-ec2.sh"
cp "$repo/deploy/"{deploy.sh,nexus.service,nginx-nexus.conf,backup-database.rb} "$scratch/app/deploy/"
: > "$MOCK_LOG"
env -u DATABASE_URL -u PGUSER -u PGHOST bash "$scratch/app/start.sh" > "$scratch/start.out" 2>&1
grep -q 'psql .*role=nexus_script_test' "$MOCK_LOG"
grep -q 'bundle .*rails db:create db:prepare' "$MOCK_LOG"
grep -q 'bundle .*rails server' "$MOCK_LOG"
if [[ $EUID -eq 0 ]]; then
  grep -q 'runuser -u postgres -- psql' "$MOCK_LOG"
  bash "$scratch/app/deploy/setup-ec2.sh" > "$scratch/setup.out" 2>&1
  cp "$scratch/etc/nexus.env" "$scratch/first.env"
  bash "$scratch/app/deploy/setup-ec2.sh" >> "$scratch/setup.out" 2>&1
  cmp "$scratch/etc/nexus.env" "$scratch/first.env"
  [[ $(stat -c %a "$scratch/etc/nexus.env") == 600 ]]
  test -f "$scratch/etc/systemd/system/nexus.service"
  test -L "$scratch/etc/nginx/sites-enabled/nexus"
  grep -q 'systemctl enable nexus nginx' "$MOCK_LOG"
  echo 'PASS: setup script, repeat-run secret preservation, and startup configuration'
else
  if bash "$scratch/app/deploy/setup-ec2.sh" > "$scratch/setup.out" 2>&1; then exit 1; fi
  grep -q 'Run with sudo' "$scratch/setup.out"
  echo 'PASS: setup rejects non-root execution (run this test with sudo for full setup checks)'
fi
echo 'PASS: local startup reaches database preparation and Rails server'
: > "$MOCK_LOG"
bash "$scratch/app/deploy/deploy.sh" -h example.test > "$scratch/deploy.out" 2>&1
grep -q 'bundle exec rails test' "$MOCK_LOG"
grep -q 'rsync .*--delete' "$MOCK_LOG"
grep -q 'pg_restore --list' "$scratch/remote-1.sh"
grep -q 'trap .*systemctl start nexus' "$scratch/remote-1.sh"
grep -q 'First deployment:' "$scratch/remote-1.sh"
grep -q 'rails db:prepare' "$scratch/remote-2.sh"
grep -q 'systemctl restart nexus' "$scratch/remote-2.sh"
grep -q 'curl .*api/health' "$MOCK_LOG"
echo 'PASS: deployment validates, backs up before sync, migrates, restarts, and checks health'
mkdir -p "$scratch/opt/nexus" "$scratch/home"
sed -e "s|/opt/nexus|$scratch/opt/nexus|g" -e "s|/etc/nexus.env|$scratch/etc/nexus.env|g" "$scratch/remote-1.sh" > "$scratch/first-deploy.sh"
touch "$scratch/etc/nexus.env"
HOME="$scratch/home" bash "$scratch/first-deploy.sh" > "$scratch/first-deploy.out" 2>&1
grep -q 'First deployment:' "$scratch/first-deploy.out"
if HOME="$scratch/home" MOCK_PSQL_TABLES=1 bash "$scratch/first-deploy.sh" > "$scratch/populated.out" 2>&1; then exit 1; fi
grep -q 'manual backup' "$scratch/populated.out"
printf '\nDATABASE_URL=postgresql://example.test/nexus\n' >> "$scratch/etc/nexus.env"
if HOME="$scratch/home" bash "$scratch/first-deploy.sh" > "$scratch/external.out" 2>&1; then exit 1; fi
grep -q 'manual backup' "$scratch/external.out"
echo 'PASS: first deployment handles an empty database and refuses to skip populated/external database backups'
: > "$MOCK_LOG"
if MOCK_BUNDLE_FAIL=1 bash "$scratch/app/deploy/deploy.sh" -h example.test > "$scratch/failure.out" 2>&1; then exit 1; fi
! grep -q '^ssh\|^rsync\|^scp' "$MOCK_LOG"
if MOCK_RSYNC_FAIL=1 bash "$scratch/app/deploy/deploy.sh" -h example.test > "$scratch/failure.out" 2>&1; then exit 1; fi
grep -q 'Deployment interrupted after backup' "$scratch/failure.out"
if bash "$scratch/app/deploy/deploy.sh" -h 'bad/host' >/dev/null 2>&1; then exit 1; fi
echo 'PASS: deployment rejects invalid hosts and stops on test/synchronization failures'
