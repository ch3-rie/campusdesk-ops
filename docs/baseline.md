# Baseline (before monitoring/automation), 2026-12-01 18:21–20:02 PHT

Source: nginx JSON logs on the server, summarised with `scripts/log-summary.py`.

| Measure | Result |
|---|---|
| HTTP requests | 610 |
| Server errors (5xx) | 0 |
| Availability | 100.00% |
| Request duration | avg 0.056 s, p95 0.102 s, max 2.434 s |
| Answers (GET /api/agents/chat/stream) | 11, avg 1.133 s, p95 1.339 s, max 1.434 s |
| Test questions | 10/10 answered; 9 pass, 1 weak (q10 generic refusal). See eval/results-baseline.csv |
| Alarms before | 0 (screenshot) |
| Backups before | 0 objects in sam10-backups (screenshot) |

These numbers set the alarm thresholds: answers-slow at 5 s (about 3.5× the slowest baseline answer),
5xx at ≥5 per 5 min (baseline 0).