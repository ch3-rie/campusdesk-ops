# Backup restore test (2026-12-01)

**Method:** restored the newest S3 backup into a throwaway MongoDB container
(same image, mongo:8.0.20, `--network none`) and compared document counts with live.
Live CampusDesk was not touched.

| Item | Result |
|---|---|
| Backup file | s3://sam10-backups-382045063760/mongo/2026-12-01T1113Z.archive.gz (29 KB) |
| Documents restored | 126 restored, 0 failed |
| Data restore time | 14 s |
| users / conversations / messages | restored 1 / 2 / 28, live 1 / 2 / 28 (match) |
| Spot check | Latest conversations "Android Campus Wi-Fi Connection" present with original timestamps |

## Recovery objectives
- **RPO (max data loss): 1 hour.** Backups run hourly (systemd timer). Anything written since the
  last backup is lost. Alarm `campusdesk-backup-missing` fires if no backup succeeds for 2 hours.
- **RTO (time to recover):**
  - Database only (server healthy): about 1 minute (14 s restore + restart of the api container).
  - Whole server lost: estimated 20–30 min. Launch an instance from the same settings, then run
    `scripts/start.sh` (config from S3 and Parameter Store), then restore the latest backup.
    *Estimated, not yet timed.*

## Repeat the test
`sudo bash /opt/campusdesk-ops/scripts/restore-test.sh`