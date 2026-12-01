REGION=ap-southeast-1
ACCT=382045063760
CONTENT_BUCKET=sam10-content-$ACCT
BACKUP_BUCKET=sam10-backups-$ACCT
APP_DIR=/opt/librechat
OPS_DIR=/opt/campusdesk-ops
SNS_TOPIC_ARN=arn:aws:sns:$REGION:$ACCT:sam10-alerts