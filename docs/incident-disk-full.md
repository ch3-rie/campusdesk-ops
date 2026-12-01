# Incident: root disk filled by runaway log (simulated), 2026-12-01

| | |
|---|---|
| Severity | SEV-3 (caught before user impact) |
| Detection | Automatic, alarm campusdesk-disk-high emailed on-call |
| Time to detect | HH:MM → HH:MM (X min) |
| Time to recover | HH:MM → HH:MM (Y min) |
| User impact | None; disk peaked at 90%, below the point where MongoDB fails |

## Timeline (PHT)
- HH:MM Runaway log grows; disk 4x% → 90% (fault injected: 1 large file under /var/log)
- HH:MM CloudWatch agent reports disk_used_percent > 80%; alarm → SNS → email
- HH:MM On-call opens runbook #disk-full; `du` finds /var/log/fault-sim
- HH:MM File removed; disk back to 4x%
- HH:MM Alarm returns to OK (email)
- HH:MM Prevention applied: Docker log caps + logrotate; containers recreated (~1 min planned downtime)

## Root cause
Docker's default `json-file` log driver has **no size limit**. Containers on this server had
`LogConfig map[]` (no max-size), so any noisy container could grow its log until the 30 GB disk is full.
At 100% MongoDB cannot write: chats fail and backups fail.

## Why it was caught
Disk usage was being measured (CloudWatch agent), alarmed at 80% (leaves headroom), and routed to email.

## Prevention
1. `/etc/docker/daemon.json`: `max-size 10m`, `max-file 3` for every container (verified with `docker inspect`).
2. `/etc/logrotate.d/campusdesk`: weekly rotation of our own logs.
3. Kept: disk alarm at 80% + runbook section `disk-full`.

## Lessons
- Defaults are not safe for long-running servers; check log limits at build time.
- Alarm at 80%, not 95%, so there is time to act.
- Runbook step "find before you delete" avoids removing database files by mistake.