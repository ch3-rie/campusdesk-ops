# CampusDesk runbook

Access: AWS console → switch role SAM10-Admin (MFA) → EC2 → campusdesk-app → Connect → Session Manager → `sudo -i`.
Never edit files in /opt/campusdesk-ops on the server; change the repo on the laptop, push, then `git pull` + `bash scripts/start.sh`.

## disk-full
**Alarm:** campusdesk-disk-high (root disk > 80%).
**Impact if ignored:** at 100% MongoDB cannot write, so chats fail and the backup fails.
1. `df -h /` to confirm.
2. `du -xh / --max-depth=3 2>/dev/null | sort -rh | head -8` to find the biggest folders.
3. Usual suspects:
   - `/var/lib/docker/containers/*/*-json.log`: container logs. Check caps: `docker inspect -f '{{.Name}} {{.HostConfig.LogConfig}}' $(docker ps -q)`. Should be max-size 10m.
   - `/var/lib/docker` images: `docker image prune -a` (removes unused images only).
   - `/var/log`: `journalctl --vacuum-size=200M`; `logrotate -f /etc/nginx/... `.
4. Delete or rotate the culprit. **Never delete** `/var/lib/docker/volumes` (MongoDB data).
5. `df -h /`; ask CampusDesk a question; wait for the OK email.
6. If the disk is genuinely full of data: EC2 → Volumes → Modify → bigger size, then `growpart /dev/nvme0n1 1 && xfs_growfs /`.

## site-down
**Alarm:** campusdesk-site-down (health check failed or not reporting).
1. Open https://d2t5r0bhxg6n04.cloudfront.net yourself.
2. On the server: `docker ps`, `systemctl status nginx`, `curl -s localhost/health`.
3. App down: `cd /opt/campusdesk-ops && bash scripts/start.sh`. nginx down: `systemctl restart nginx`.
4. Server unreachable: EC2 console → status checks → reboot. If the instance is lost, follow docs/restore-test.md (full rebuild).
5. Check `docker logs --tail 50 LibreChat` for errors (e.g. Gemini 404/503: model retired or overloaded; change model in librechat.yaml.tpl).

## backup-failed / backup-missing
1. `tail -5 /var/log/campusdesk/backup.log`; `systemctl list-timers | grep campusdesk`.
2. Run once by hand: `systemctl start campusdesk-backup.service` and read the log line.
3. Timer missing: `systemctl enable --now campusdesk-backup.timer`.
4. Debug: `bash -x /opt/campusdesk-ops/scripts/backup.sh`.

## answers-slow / 5xx-errors
1. Dashboard: is it all requests or only answers? Answers only usually means the Gemini API is slow or rate-limited.
2. `docker logs --tail 100 LibreChat | grep -i error`.
3. `docker stats --no-stream` for CPU/memory pressure.

## Known gotchas
- Logo/theme not updating: browser cache. Hard reload or Incognito.
- `cp: overwrite?` prompts as root: use `\cp`.
- `curl localhost` gives the nginx 404 page: the default server block is back in nginx.conf.
- Commands in the wrong terminal: AWS changes in CloudShell (`~ $`), docker/systemctl on the server (`[root@ip-…]#`).