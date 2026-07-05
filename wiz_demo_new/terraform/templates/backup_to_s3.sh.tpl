#!/usr/bin/env bash
# Dumps the MongoDB database and uploads the archive to S3.
# Installed by user-data and invoked daily at 20:00 America/New_York by cron.
set -euo pipefail

AWS_REGION="${aws_region}"
SECRET_ID="${secret_id}"
BUCKET="${bucket}"

TIMESTAMP=$(date -u +%Y-%m-%dT%H-%M-%SZ)
WORKDIR=$(mktemp -d)
trap 'rm -rf "$WORKDIR"' EXIT

SECRET_JSON=$(aws secretsmanager get-secret-value \
  --region "$AWS_REGION" \
  --secret-id "$SECRET_ID" \
  --query SecretString --output text)

MONGO_USERNAME=$(echo "$SECRET_JSON" | jq -r .username)
MONGO_PASSWORD=$(echo "$SECRET_JSON" | jq -r .password)
MONGO_DATABASE=$(echo "$SECRET_JSON" | jq -r .database)

ARCHIVE="$WORKDIR/$MONGO_DATABASE-$TIMESTAMP.gz"

mongodump \
  --host 127.0.0.1 \
  --port 27017 \
  --username "$MONGO_USERNAME" \
  --password "$MONGO_PASSWORD" \
  --authenticationDatabase "$MONGO_DATABASE" \
  --db "$MONGO_DATABASE" \
  --archive="$ARCHIVE" \
  --gzip

aws s3 cp "$ARCHIVE" \
  "s3://$BUCKET/mongodb-backups/$MONGO_DATABASE-$TIMESTAMP.gz" \
  --region "$AWS_REGION"

echo "$(date -u) backup uploaded: s3://$BUCKET/mongodb-backups/$MONGO_DATABASE-$TIMESTAMP.gz"
