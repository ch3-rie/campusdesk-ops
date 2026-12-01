#!/usr/bin/env bash
# Rebuild CampusDesk: content from S3, secrets from Parameter Store, config, restart.
set -euo pipefail
source /opt/campusdesk-ops/scripts/settings.sh

# 1. knowledge content from S3 (the AWS integration)
rm -rf /opt/campusdesk-content && mkdir -p /opt/campusdesk-content
aws s3 sync "s3://$CONTENT_BUCKET/content/" /opt/campusdesk-content/ --region "$REGION"

# 2. build librechat.yaml (fails loudly if no content)
python3 "$OPS_DIR/scripts/build-config.py" /opt/campusdesk-content \
  "$OPS_DIR/librechat/librechat.yaml.tpl" "$APP_DIR/librechat.yaml"

# 3. .env = non-secret base + secrets from Parameter Store (root-only file, never in git)
umask 077
\cp "$OPS_DIR/librechat/env.base" "$APP_DIR/.env"
aws ssm get-parameters-by-path --path /sam10/campusdesk/ --with-decryption --region "$REGION" \
  --query 'Parameters[].[Name,Value]' --output text |
  while read -r name value; do echo "${name##*/}=${value}" >> "$APP_DIR/.env"; done

# 4. branding + compose override, then start
\cp -r "$OPS_DIR/librechat/branding" "$APP_DIR/"
\cp "$OPS_DIR/librechat/docker-compose.override.yml" "$APP_DIR/"
cd "$APP_DIR" && docker compose up -d && docker compose restart api
echo "CampusDesk started $(date -Is)"