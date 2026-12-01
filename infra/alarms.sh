I=i-091b0446c4c51b639
T=$TOPIC
NS=CampusDesk

# 1) Site down: health check failed (or the checker stopped running)
aws cloudwatch put-metric-alarm --alarm-name campusdesk-site-down \
  --alarm-description "Health check to /health failed. Runbook: docs/runbook.md#site-down" \
  --namespace $NS --metric-name HealthCheckOK --statistic Minimum --period 900 \
  --evaluation-periods 1 --threshold 1 --comparison-operator LessThanThreshold \
  --treat-missing-data breaching --alarm-actions $T --ok-actions $T

# 2) Health check slow
aws cloudwatch put-metric-alarm --alarm-name campusdesk-health-slow \
  --alarm-description "Health check latency over 3 s twice in a row" \
  --namespace $NS --metric-name HealthCheckLatencyMs --statistic Average --period 900 \
  --evaluation-periods 2 --threshold 3000 --comparison-operator GreaterThanThreshold \
  --treat-missing-data notBreaching --alarm-actions $T

# 3) Server errors
aws cloudwatch put-metric-alarm --alarm-name campusdesk-5xx-errors \
  --alarm-description "5 or more HTTP 5xx in 5 minutes" \
  --namespace $NS --metric-name Errors5xx --statistic Sum --period 300 \
  --evaluation-periods 1 --threshold 5 --comparison-operator GreaterThanOrEqualToThreshold \
  --treat-missing-data notBreaching --alarm-actions $T --ok-actions $T

# 4) Answers slow (baseline avg 1.12 s, max 1.43 s)
aws cloudwatch put-metric-alarm --alarm-name campusdesk-answers-slow \
  --alarm-description "p95 answer time over 5 s in 2 of 3 five-minute periods" \
  --namespace $NS --metric-name AnswerSeconds --extended-statistic p95 --period 300 \
  --evaluation-periods 3 --datapoints-to-alarm 2 --threshold 5 --comparison-operator GreaterThanThreshold \
  --treat-missing-data notBreaching --alarm-actions $T

# 5) CPU high
aws cloudwatch put-metric-alarm --alarm-name campusdesk-cpu-high \
  --alarm-description "CPU over 80% for 10 minutes" \
  --namespace AWS/EC2 --metric-name CPUUtilization --dimensions Name=InstanceId,Value=$I \
  --statistic Average --period 300 --evaluation-periods 2 --threshold 80 \
  --comparison-operator GreaterThanThreshold --alarm-actions $T

# 6) Memory high
aws cloudwatch put-metric-alarm --alarm-name campusdesk-memory-high \
  --alarm-description "Memory over 85% for 10 minutes" \
  --namespace $NS --metric-name mem_used_percent --dimensions Name=InstanceId,Value=$I \
  --statistic Average --period 300 --evaluation-periods 2 --threshold 85 \
  --comparison-operator GreaterThanThreshold --alarm-actions $T

# 7) Disk high (this is the one the Phase 8 fault will trip)
aws cloudwatch put-metric-alarm --alarm-name campusdesk-disk-high \
  --alarm-description "Root disk over 80% used. Runbook: docs/runbook.md#disk-full" \
  --namespace $NS --metric-name disk_used_percent --dimensions Name=InstanceId,Value=$I \
  --statistic Maximum --period 300 --evaluation-periods 1 --threshold 80 \
  --comparison-operator GreaterThanThreshold --alarm-actions $T --ok-actions $T

# 8) Instance failing AWS status checks
aws cloudwatch put-metric-alarm --alarm-name campusdesk-instance-status \
  --alarm-description "EC2 status check failed" \
  --namespace AWS/EC2 --metric-name StatusCheckFailed --dimensions Name=InstanceId,Value=$I \
  --statistic Maximum --period 60 --evaluation-periods 2 --threshold 1 \
  --comparison-operator GreaterThanOrEqualToThreshold --alarm-actions $T

# 9) Backup reported failure
aws cloudwatch put-metric-alarm --alarm-name campusdesk-backup-failed \
  --alarm-description "backup.sh logged BACKUP FAILED" \
  --namespace $NS --metric-name BackupFailed --statistic Sum --period 3600 \
  --evaluation-periods 1 --threshold 1 --comparison-operator GreaterThanOrEqualToThreshold \
  --treat-missing-data notBreaching --alarm-actions $T

  
# 10) No successful backup in 2 hours (create after the first unattended backup)
aws cloudwatch put-metric-alarm --alarm-name campusdesk-backup-missing \
  --alarm-description "No successful backup in 2 hours (timer stopped or server down)" \
  --namespace CampusDesk --metric-name BackupOK --statistic Sum --period 3600 \
  --evaluation-periods 2 --threshold 1 --comparison-operator LessThanThreshold \
  --treat-missing-data breaching --alarm-actions $TOPIC