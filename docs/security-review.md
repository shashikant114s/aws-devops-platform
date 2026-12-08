### Infrastructure Security Review

Terraform configurations were scanned using Checkov v3.4.14.

- Passed checks: 149
- Failed checks: 12
- Skipped checks: 0

The remaining findings relate to additional encryption key management, log retention, secret rotation, S3 access auditing, event notifications and cross-region replication.

These controls require further review based on production security, compliance and operational requirements. They have not been implemented solely to satisfy static analysis checks.

See [Security Review](docs/security-review.md) for individual findings and design decisions.

No live AWS infrastructure has been provisioned or verified.