# Monitoring

**Dashboard:** CloudWatch → Dashboards → CampusDesk
**Alerts:** SNS topic `sam10-alerts` → on-call email (confirmed subscription)

## Signals
| Signal | Source | How |
|---|---|---|
| Site up / latency | Lambda `campusdesk-healthcheck`, every 15 min (EventBridge Scheduler) | Custom metrics HealthCheckOK, HealthCheckLatencyMs |
| Requests, 5xx | nginx JSON access log → CloudWatch agent → `/campusdesk/nginx-access` | Metric filters Requests, Errors5xx |
| Questions, answer time | nginx chat log → `/campusdesk/nginx-chat` | Metric filters Questions, AnswerSeconds (stream duration) |
| CPU | EC2 built-in | AWS/EC2 CPUUtilization |
| Memory, disk | CloudWatch agent | mem_used_percent, disk_used_percent |
| Backups | `/var/log/campusdesk/backup.log` → `/campusdesk/backup` | Metric filters BackupOK, BackupFailed |

## Alarms (10)
| Alarm | Fires when | Why this threshold |
|---|---|---|
| campusdesk-site-down | Health check fails (or no check for 15 min) | Users can't reach the site |
| campusdesk-health-slow | Health latency > 3 s, twice | Baseline ~0.4 s |
| campusdesk-5xx-errors | ≥ 5 server errors in 5 min | Baseline 0 |
| campusdesk-answers-slow | p95 answer > 5 s in 2 of 3 periods | Baseline avg 1.12 s, max 1.43 s |
| campusdesk-cpu-high | CPU > 80% for 10 min | Headroom before slowdown |
| campusdesk-memory-high | Memory > 85% for 10 min | Containers could be OOM-killed |
| campusdesk-disk-high | Root disk > 80% | Mongo and logs need free space |
| campusdesk-instance-status | EC2 status check fails | Hardware or OS problem |
| campusdesk-backup-failed | Backup logged FAILED | Data protection |
| campusdesk-backup-missing | No successful backup in 2 h | Timer stopped or server down |

## Alert delivery drill (2026-12-01)
Forced `campusdesk-5xx-errors` into ALARM with `set-alarm-state` at 19:37.
ALARM email arrived within a minute; the alarm returned to OK on real data at 19:38 and sent an OK email.