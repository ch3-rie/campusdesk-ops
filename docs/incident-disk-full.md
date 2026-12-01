# Incident: root disk filled by runaway log (simulated), 2026-12-01

| | |
|---|---|
| Severity | SEV-3 (caught before user impact) |
| Detection | Automatic: alarm campusdesk-disk-high emailed on-call |
| Time to detect | 21:23:34 → 21:25:38 (about 2 min) |
| Time to recover | 21:23:34 → 21:30:38 OK email (about 7 min; disk back to 38% by 21:28) |
| User impact | None; disk peaked at 91%, below the point where MongoDB fails |

## Timeline (PHT, 2026-12-01)
- 21:22:48 Pre-check: disk 38%; Docker json-file driver, no daemon.json, all containers `LogConfig map[]` (no limit)
- 21:23:34 Fault injected: 15 GB runaway log under /var/log; disk 91%
- 21:24:34 Responder (already on console) runs `du`; finds /var/log/fault-sim (16 G)
- 21:24:48 File deleted (XFS released space in the background; disk 38% by 21:28:29)
- 21:25:38 Alarm fired independently: ALARM email (datapoint 90.0%)
- 21:30:38 Alarm back to OK: OK email (datapoint 37.7%)
- 21:33–21:35 Prevention applied: /etc/docker/daemon.json log caps + logrotate; containers recreated
  (planned ~1 min downtime); all containers `max-file:3 max-size:10m`; /health 200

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