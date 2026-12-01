#!/usr/bin/env bash
# Restore the newest S3 backup into an isolated scratch MongoDB and compare with live. Never touches live data.
set -euo pipefail
source /opt/campusdesk-ops/scripts/settings.sh
B=s3://$BACKUP_BUCKET/mongo
IMG=$(docker inspect -f '{{.Config.Image}}' chat-mongodb)
docker rm -f restore-test >/dev/null 2>&1 || true
docker run -d --name restore-test --network none "$IMG" >/dev/null && sleep 8
LATEST=$(aws s3 ls $B/ --region $REGION | sort | tail -1 | awk '{print $4}')
echo "Restoring $LATEST"
START=$(date +%s)
aws s3 cp $B/$LATEST - --region $REGION | docker exec -i restore-test mongorestore --archive --gzip 2>&1 | tail -1
echo "RESTORE TIME: $(( $(date +%s) - START )) s"
Q='printjson({users: db.users.countDocuments(), conversations: db.conversations.countDocuments(), messages: db.messages.countDocuments()})'
echo "--- RESTORED ---"; docker exec restore-test mongosh --quiet LibreChat --eval "$Q"
echo "--- LIVE ---";     docker exec chat-mongodb mongosh --quiet LibreChat --eval "$Q"
docker rm -f restore-test >/dev/null
echo "Scratch container removed."