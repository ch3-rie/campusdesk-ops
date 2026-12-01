#!/usr/bin/env python3
"""Summarise a CampusDesk nginx JSON log. Usage: log-summary.py LOGFILE [path-filter]"""
import json, sys, statistics
path, only = sys.argv[1], (sys.argv[2] if len(sys.argv) > 2 else "")
rows = []
for line in open(path):
    try: r = json.loads(line)
    except ValueError: continue
    if only in r.get("path", ""): rows.append(r)
if not rows: sys.exit("no matching lines")
d = sorted(r["duration_s"] for r in rows)
errs = sum(1 for r in rows if r["status"] >= 500)
p95 = d[max(0, round(0.95 * len(d)) - 1)]
print(f"window   {rows[0]['time']} -> {rows[-1]['time']}")
print(f"requests {len(rows)}   5xx {errs}   availability {100*(1-errs/len(rows)):.2f}%")
print(f"duration avg {statistics.mean(d):.3f}s  p95 {p95:.3f}s  max {d[-1]:.3f}s")