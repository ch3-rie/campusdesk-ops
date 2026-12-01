# Security

| Control | How | Evidence |
|---|---|---|
| MFA everywhere | Root and IAM user `sean` have MFA; root not used day-to-day | Credential report: mfa_active=true for both |
| No shared admin / least privilege | `sean` has no standing permissions: only AssumeAdminWithMFA + change own password. All admin work via role `SAM10-Admin` (MFA required, 12 h) | IAM screenshots |
| No long-lived keys | No access keys on root or `sean`; server uses an instance role; Lambda uses its own role | Credential report: access_key_*_active=false |
| No secrets in code | `.env` git-ignored; secrets in SSM Parameter Store (SecureString), pulled at start by `start.sh` | gitleaks: no leaks found |
| Audit trail | CloudTrail `sam10-trail`, multi-region, to S3 | CloudTrail screenshot |
| HTTPS only | Users reach CampusDesk only via CloudFront (HTTPS) | Padlock screenshot |
| Origin locked down | Security group allows port 80 only from the CloudFront origin-facing prefix list; no SSH (port 22 closed); admin access via SSM Session Manager | SG rules; direct IP times out |
| App not exposed | LibreChat bound to 127.0.0.1:3080, reachable only through nginx | `ss -tlnp` |
| No public sign-up | `ALLOW_REGISTRATION=false` | Login page has no Sign up |
| Least-privilege service roles | EC2 role: S3 read content, write (no delete) backups, publish to one SNS topic; Lambda: PutMetricData only in `CampusDesk` namespace | infra/*.json |
| Encryption at rest | EBS default encryption on; S3 SSE (AES256); S3 Block Public Access on | `aws s3control` output |
| API key restricted | Gemini key limited to Gemini API and server IP 13.251.0.43 | Google Cloud screenshot |
| IMDSv2 | Required on the instance | EC2 details |

## Known gaps (honest trade-offs)
- **GuardDuty** not available on the AWS Free plan account.
- **AWS WAF** not enabled (about $14/month); CloudFront plus the locked-down origin is the compromise.
- **Single instance, one AZ**: no high availability; recovery relies on backups (RPO 1 h).
- Questions containing a `"` character are cut short in the request log (nginx regex limitation).

## Findings fixed during review
- Account-level S3 Block Public Access was not enabled (buckets were protected individually). Enabled 2026-12-01.
- IAM user `sean` had ReadOnlyAccess, which allowed reading backups and secrets without the MFA role. Removed 2026-12-01.
- A leftover second CloudTrail bucket from a first attempt was emptied and deleted.