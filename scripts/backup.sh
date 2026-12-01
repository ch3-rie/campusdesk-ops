#!/usr/bin/env bash
# Hourly: MongoDB dump + uploaded files to S3. One log line per run in /var/log/campusdesk/backup.log
set -euo pipefail
source /opt/campusdesk-ops/scripts/settings.sh
TS=$(date -u +%Y-%m-%dT%H%MZ)
LOG=/var/log/campusdesk/backup.log
mkdir -p /var/log/campusdesk
trap 'echo "$(date -Is) BACKUP FAILED ts=$TS" >> $LOG
      aws sns publish --region $REGION --topic-arn $SNS_TOPIC_ARN --subject "CampusDesk backup FAILED" \
        --message "Backup $TS failed on $(hostname)" >/dev/null || true' ERR

docker exec chat-mongodb mongodump --db LibreChat --archive --gzip \
  | aws s3 cp - "s3://$BACKUP_BUCKET/mongo/$TS.archive.gz" --region "$REGION"
SIZE=$(aws s3 ls "s3://$BACKUP_BUCKET/mongo/$TS.archive.gz" --region "$REGION" | awk '{print $3}')
echo "$(date -Is) BACKUP OK ts=$TS mongo_bytes=$SIZE trigger=${INVOCATION_ID:+systemd}" >> $LOG