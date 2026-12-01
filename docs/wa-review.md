# Well-Architected review: CampusDesk (2026-12-01)

## Before → after
| Measure | Before (18:21–20:02) | After (to 22:49) |
|---|---|---|
| Alarms | 0 | 10 (all OK; delivery drill + real disk alarm proven) |
| Backups | 0 | Hourly, 4+ in S3; restore tested (126 docs, 14 s) |
| Monitoring | Raw logs on the server only | CloudWatch agent, 6 metric filters, dashboard, external health check |
| Test questions | 9 pass, 1 weak (of 10) | 13/13 pass |
| Answer time (stream) | avg 1.13 s, p95 1.34 s, max 1.43 s | avg 1.17 s, p95 1.71 s, max 2.11 s (no meaningful change) |
| Availability (all requests) | 100% (610 req) | 99.93% (1,399 req; 1 × 502 during a planned restart) |
| Security findings open | 3 unknown | 3 found and fixed (S3 account block, sean ReadOnlyAccess, leftover bucket) |
| Disk-full risk | Container logs unlimited | Capped (10 MB × 3 per container) + logrotate; alarm at 80% |

## Pillars
### Operational excellence
- **Doing:** everything in git (config, scripts, IAM policies, alarms, dashboard); config built from S3 content plus Parameter Store at start; runbook linked from alarm descriptions; incident report for the disk-full fault; baseline then change then re-test.
- **Gap:** deploys are manual (`git pull && start.sh`). **Next:** run start.sh via SSM Run Command from a GitHub Action.

### Security
- **Doing:** MFA on root and sean; sean has no standing permissions (MFA role only); no access keys; secrets in SSM SecureString; gitleaks clean; CloudTrail; HTTPS via CloudFront; origin open only to the CloudFront prefix list; app on 127.0.0.1; registration closed; least-privilege EC2 and Lambda roles; S3 Block Public Access + SSE; Gemini key restricted by API and IP.
- **Gap:** no WAF (cost), no GuardDuty (Free plan). **Next:** WAF rate-limit rule if traffic grows.

### Reliability
- **Doing:** hourly backups (RPO 1 h), restore tested (database RTO about 1 min), external health check every 15 min, backup-failed and backup-missing alarms, disk alarm with headroom, Docker log caps.
- **Gap:** single instance, one AZ; every restart is downtime (seen: 1 × 502). Full-server RTO is estimated (20–30 min), not timed. **Next:** time a full rebuild; consider a second instance behind a load balancer.

### Performance efficiency
- **Doing:** measured answer time (AnswerSeconds p95) with an alarm at 5 s, about 3.5× normal; nginx streams answers without buffering; CloudFront in front.
- **Finding:** answer time is dominated by the Gemini API (about 1–2 s), not the server (CPU and memory low on the dashboard).
- **Next:** if the model is slow or overloaded (503s seen during setup), switch model in one template line.

### Cost optimization
- **Doing:** one instance, gp3 storage, short log retention (14–30 days), S3 lifecycle on backups, free-tier alarms (10), budget alert, Gemini free tier.
- **Gap:** m7i-flex.large is larger than the measured load needs. **Next:** stop the instance when not demoing; try a smaller size and watch memory_used_percent.

### Sustainability
- **Doing:** no idle extra resources; small backups (about 30 KB); logs expire.
- **Next:** stop the instance outside demo time; consider a Graviton (arm64) instance.

## Change log from this review
1. Content: non-IT topics now name the right office; labs closed on Sundays.
2. Prompt rule v1 fixed q10 but **regressed q9** (car Bluetooth answered as "parking"). The re-test caught it.
3. Prompt rule v2 limits redirects to topics the documents list; q9 fixed; all 13 pass.
Lesson: every prompt change needs the full test set, not just the question it was meant to fix.