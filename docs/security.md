# Security

## Implemented Controls

### Infrastructure

- Private EKS API endpoint and private worker nodes.
- Encrypted Terraform state with versioning and state locking.
- Encrypted worker node storage and IMDSv2 enforcement.
- ECR image scanning and immutable image tags.
- Separate IAM roles for image publishing and application deployment.
- AWS Secrets Manager and EKS Pod Identity configuration.

### Application and Containers

- Multi-stage container build.
- Non-root application runtime.
- Read-only root filesystem.
- Restricted Linux capabilities and privilege escalation.
- Kubernetes resource requests, limits and health probes.

### CI/CD

- GitHub Actions OIDC authentication.
- Application tests, Terraform validation and Helm validation.
- Trivy container vulnerability scanning.
- Checkov infrastructure security scanning.
- Manual deployment workflow with successful CI verification.

### Observability

- Internal monitoring and logging services.
- Existing-secret configuration for production Grafana credentials.
- Application-specific log discovery and collection.

## Security Scanning Policy

Trivy reports HIGH and CRITICAL vulnerabilities and blocks builds when fixable vulnerabilities at these severity levels are detected.

Checkov findings are reported as advisory results for infrastructure security review.

Passing CI does not imply that all security risks have been eliminated.

## Known Limitations

| Area | Limitation |
|---|---|
| Infrastructure scanning | Outstanding Checkov findings require review before production deployment. |
| Container vulnerabilities | Unpatched vulnerabilities may remain in the base image. |
| Secrets management | Secret retrieval and rotation have not been validated on AWS. |
| Logging | Loki authentication and network access restrictions require production hardening. |
| Collector permissions | Alloy RBAC requires least-privilege review. |
| Monitoring | Discovery scope requires restriction in shared production clusters. |
| Deployment | AWS infrastructure and the production CD workflow have not been executed. |
| Repository controls | Enforcement depends on repository settings and available GitHub plan features. |

## Production Readiness

The repository demonstrates infrastructure automation, deployment workflows and security controls for the technical assessment.

Before production use, outstanding security findings must be reviewed, access controls hardened, AWS integrations validated and operational requirements confirmed.

- Namespace-scoped Alloy RBAC restricts pod discovery
  and log access to the sample-api namespace.
- Collector access to unrelated namespaces and
  Kubernetes Secrets is denied.