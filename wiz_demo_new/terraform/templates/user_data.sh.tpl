#!/usr/bin/env bash
set -euo pipefail

# Wait for mongod (started by systemd from the baked AMI) to accept local connections.
for i in $(seq 1 30); do
  if mongosh --quiet --eval "db.adminCommand('ping')" >/dev/null 2>&1; then
    break
  fi
  sleep 2
done

fetch_secret() {
  aws secretsmanager get-secret-value \
    --region "${aws_region}" \
    --secret-id "$1" \
    --query SecretString --output text
}

ADMIN_JSON=$(fetch_secret "${admin_secret_id}")
ADMIN_USERNAME=$(echo "$ADMIN_JSON" | jq -r .username)
ADMIN_PASSWORD=$(echo "$ADMIN_JSON" | jq -r .password)
ADMIN_DATABASE=$(echo "$ADMIN_JSON" | jq -r .database)
ADMIN_ROLES=$(echo "$ADMIN_JSON" | jq -c .roles)

APP_JSON=$(fetch_secret "${app_secret_id}")
APP_USERNAME=$(echo "$APP_JSON" | jq -r .username)
APP_PASSWORD=$(echo "$APP_JSON" | jq -r .password)
APP_DATABASE=$(echo "$APP_JSON" | jq -r .database)
APP_ROLES=$(echo "$APP_JSON" | jq -c .roles)

# 1) Create the admin/root user via MongoDB's localhost exception. The exception
#    permits createUser but NOT usersInfo/getUser, so we must call createUser
#    directly (no getUser guard) and tolerate "already exists" for idempotency.
#    The admin must be created first, in the admin database.
mongosh --quiet <<EOF
use $ADMIN_DATABASE
try {
  db.createUser({
    user: "$ADMIN_USERNAME",
    pwd: "$ADMIN_PASSWORD",
    roles: $ADMIN_ROLES.map(r => ({ role: r, db: "$ADMIN_DATABASE" }))
  });
  print("created admin user $ADMIN_USERNAME");
} catch (e) {
  if (/already exists/.test(e.message)) { print("admin user already exists"); }
  else { throw e; }
}
EOF

# 2) The localhost exception is now closed, so authenticate as the admin to
#    create the application user in its own database.
mongosh --quiet -u "$ADMIN_USERNAME" -p "$ADMIN_PASSWORD" --authenticationDatabase "$ADMIN_DATABASE" <<EOF
use $APP_DATABASE
try {
  db.createUser({
    user: "$APP_USERNAME",
    pwd: "$APP_PASSWORD",
    roles: $APP_ROLES.map(r => ({ role: r, db: "$APP_DATABASE" }))
  });
  print("created app user $APP_USERNAME");
} catch (e) {
  if (/already exists/.test(e.message)) { print("app user already exists"); }
  else { throw e; }
}
EOF

# --- Daily backup to S3 at 20:00 America/New_York -------------------------
# mongodb-database-tools provides mongodump (not included by mongodb-org shell).
if ! command -v mongodump >/dev/null 2>&1; then
  yum install -y mongodb-database-tools
fi

# Amazon Linux 2023 has no cron by default; install it so /etc/cron.d works.
yum install -y cronie
systemctl enable --now crond
mkdir -p /etc/cron.d

install -m 0755 /dev/stdin /usr/local/bin/mongodb_backup_to_s3.sh <<'BACKUP_EOF'
${backup_script}
BACKUP_EOF

# CRON_TZ pins the schedule to Eastern Time so it stays 8 PM ET across DST.
cat > /etc/cron.d/mongodb-backup <<'CRON_EOF'
CRON_TZ=America/New_York
0 20 * * * root /usr/local/bin/mongodb_backup_to_s3.sh >> /var/log/mongodb-backup.log 2>&1
CRON_EOF
chmod 0644 /etc/cron.d/mongodb-backup
