# Automations

Both run unattended on a schedule. Neither needs a person, a laptop, or an open terminal.

## 1. Hourly database backup
| | |
|---|---|
| What | `mongodump` of the LibreChat database, gzip, streamed to `s3://sam10-backups-382045063760/mongo/<UTC time>.archive.gz` |
| Where it runs | On the EC2 server: `scripts/backup.sh` |
| Trigger | systemd timer `campusdesk-backup.timer` (`OnCalendar=hourly`, `Persistent=true`, so a run missed during downtime happens at boot) |
| Logging | One line per run in `/var/log/campusdesk/backup.log` → CloudWatch Logs `/campusdesk/backup` → metrics BackupOK / BackupFailed |
| On failure | Script traps the error, logs `BACKUP FAILED`, publishes to SNS `sam10-alerts`. Alarms `backup-failed` (ran and failed) and `backup-missing` (did not run for 2 h) |
| Permissions | EC2 role can PutObject/GetObject/ListBucket on the backups bucket only; **no delete** |
| Retention | S3 versioning + lifecycle on the bucket |
| Proof | Manual test 19:13; unattended runs 20:00 and 21:00 PHT (`trigger=systemd`), 3 objects in S3 |
| Restore tested | Yes, see `docs/restore-test.md` (126 docs, 14 s) |

## 2. External health check every 15 minutes
| | |
|---|---|
| What | Lambda `campusdesk-healthcheck` (Python 3.12) calls `https://d2t5r0bhxg6n04.cloudfront.net/health` with a 10 s timeout |
| Where it runs | AWS Lambda, outside the server, so it still reports when the server is down |
| Trigger | EventBridge Scheduler `campusdesk-health-15min`, `rate(15 minutes)`, payload `{"source":"eventbridge-scheduler"}` |
| Output | Custom metrics `CampusDesk/HealthCheckOK` (1/0) and `HealthCheckLatencyMs`; one JSON log line per run (14-day retention) |
| On failure | Alarm `campusdesk-site-down` (also fires if the checker stops reporting) and `campusdesk-health-slow` |
| Permissions | Lambda role: basic logging + `cloudwatch:PutMetricData` restricted to namespace `CampusDesk` |
| Proof | Manual test 19:22; N scheduled runs between 19:41 and 21:xx PHT, all `"ok": 1` |

## Why these two
The backup protects the data (the thing we cannot rebuild). The health check watches the service
from the user's side, through CloudFront and HTTPS, which is the only view that matters to a student.