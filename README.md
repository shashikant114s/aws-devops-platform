# AWS DevOps Platform

A DevOps technical assessment demonstrating AWS infrastructure as code, containerization, Kubernetes deployment, CI/CD, monitoring, centralized logging and security using a lightweight FastAPI application.

The application and Kubernetes platform were validated locally using Docker and Minikube. GitHub Actions CI was executed successfully. AWS infrastructure and the production CD workflow are provided as code; live AWS provisioning and deployment were not performed.

## Architecture

```mermaid
flowchart LR
    DEV[Developer] --> GH[GitHub Actions CI]
    GH --> CD[Manual CD]
    CD -->|OIDC| ECR[Amazon ECR]
    CD --> RUNNER[VPC-connected runner]
    RUNNER --> EKS[Private Amazon EKS]
    ECR -->|Image pull| EKS
    TF[Terraform] -.-> ECR
    TF -.-> EKS
    TF -.-> AWS[VPC, IAM, S3 state, Secrets Manager]
    EKS --> APP[Sample API]
    APP -->|Metrics| PROM[Prometheus]
    PROM --> AM[Alertmanager]
    APP -->|Logs| ALLOY[Grafana Alloy]
    ALLOY --> LOKI[Loki]
    GRAF[Grafana] --> PROM
    GRAF --> LOKI
```

The diagram represents the proposed AWS deployment, not a live environment. See [Platform Architecture](docs/architecture.md) for detailed diagrams and design decisions.

## Assessment Requirement Mapping

| Requirement | Implementation | Location |
|---|---|---|
| AWS infrastructure | Modular Terraform | [`terraform/`](terraform/) |
| Containerization | Multi-stage Docker image | [`app/Dockerfile`](app/Dockerfile) |
| Kubernetes deployment | Helm chart | [`helm/sample-api/`](helm/sample-api/) |
| CI/CD | GitHub Actions | [`.github/workflows/`](.github/workflows/) |
| Monitoring and alerting | Prometheus, Grafana, Alertmanager | [`observability/monitoring/`](observability/monitoring/) |
| Centralized logging | Loki and Grafana Alloy | [`observability/logging/`](observability/logging/) |
| Security | IAM, OIDC, Secrets Manager, RBAC and scanning | [Security](docs/security.md) |
| Documentation | Architecture, validation and runbooks | [`docs/`](docs/) |

## Repository Structure

```text
.
├── .github/workflows/       # CI and CD workflows
├── app/                     # FastAPI source, tests and Dockerfile
├── terraform/
│   ├── bootstrap/           # Remote state infrastructure
│   ├── modules/             # VPC, ECR, EKS, IAM and secrets
│   └── environments/production/
├── helm/sample-api/         # Application chart and environment values
├── observability/
│   ├── monitoring/          # Metrics, dashboards and alert rules
│   └── logging/             # Loki, Alloy, RBAC and datasource
├── scripts/                 # Terraform validation scripts
└── docs/                    # Architecture, security and runbooks
```

## Prerequisites

- Python 3.11, Docker, Git
- Terraform 1.13.3 (configuration supports >= 1.10 and < 2.0), AWS provider 6.x
- Minikube, kubectl and Helm 3.19.0
- AWS CLI and authorized AWS access only for live deployment

Commands below use Bash unless marked PowerShell. Run from the repository root unless specified otherwise.

## Quick Start

### 1. Run the application locally

Windows PowerShell:

```powershell
cd app
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements-dev.txt
python -m pytest -v
python -m ruff check src tests
python -m ruff format --check src tests
python -m pip check
python -m uvicorn src.main:app --host 127.0.0.1 --port 8000
```

On Linux/macOS, activate the virtual environment with `source .venv/bin/activate`.

| Endpoint | Purpose |
|---|---|
| `/` | Application overview |
| `/health/live` | Liveness |
| `/health/ready` | Readiness |
| `/api/v1/info` | Application information |
| `/metrics` | Prometheus metrics |
| `/docs` | Interactive API documentation |

Configuration is provided through `APP_NAME`, `APP_VERSION` and `APP_ENV`. Application request logs are emitted as JSON to stdout.

### 2. Build and run with Docker

From the repository root:

```bash
docker build --pull -t aws-devops-platform:1.0.0 -f app/Dockerfile app
docker run -d --name devops-sample-api \
  -p 127.0.0.1:8080:8000 --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,size=64m \
  --cap-drop ALL --security-opt no-new-privileges:true \
  --memory 256m --cpus 0.5 -e APP_ENV=local-docker \
  aws-devops-platform:1.0.0
```

After the container is ready:

```bash
curl -f http://localhost:8080/health/ready
docker exec devops-sample-api id
docker logs devops-sample-api
docker rm -f devops-sample-api
```

The image uses a multi-stage Python 3.11 Debian Trixie slim build, pinned runtime dependencies and a non-root user (UID 10001).

### 3. Deploy to local Kubernetes

```bash
minikube start -p devops-assessment --driver=docker \
  --cpus=2 --memory=4096 --kubernetes-version=v1.34.1
minikube addons enable metrics-server -p devops-assessment
minikube image load aws-devops-platform:1.0.0 -p devops-assessment
helm lint helm/sample-api -f helm/sample-api/values-local.yaml
helm upgrade --install sample-api helm/sample-api \
  --kube-context devops-assessment --namespace sample-api \
  --create-namespace -f helm/sample-api/values-local.yaml \
  --atomic --wait --timeout 5m
kubectl --context devops-assessment get all -n sample-api
kubectl --context devops-assessment port-forward \
  svc/sample-api 8080:80 -n sample-api
```

Access the API at `http://localhost:8080`. The chart includes health probes, resource limits, a ClusterIP service, two initial replicas, HPA, PDB and restricted container security settings. Additional cluster resources may be needed for the observability stack.

## AWS Infrastructure

The production Terraform environment targets `ap-south-1`.

| Component | Configuration |
|---|---|
| Remote state | Encrypted, versioned S3 bucket with native state locking |
| VPC | Two availability zones, two public and two private subnets, NAT gateway per AZ |
| ECR | Private registry, immutable tags, scan on push and lifecycle rules |
| EKS | Kubernetes 1.34, private API, managed private nodes (2–4), encrypted gp3 root volumes |
| IAM | GitHub OIDC, separate publishing and deployment roles, namespace-scoped EKS access |
| Secrets Manager | Application secret metadata and scoped EKS Pod Identity association |
| AWS logging | VPC flow logs and EKS control plane logs in CloudWatch |

### Validate without provisioning AWS resources

```bash
bash scripts/validate-terraform.sh
```

Windows PowerShell:

```powershell
.\scripts\validate-terraform.ps1
```

The scripts check formatting, initialize providers without the remote backend, validate configurations and execute mock-provider tests. Provider lock files are tracked.

See the [Terraform deployment runbook](docs/runbooks/terraform-deployment.md) for live deployment prerequisites and instructions. No AWS resources were provisioned for this assessment.

## CI/CD Pipeline

### Continuous Integration

[CI workflow](.github/workflows/ci.yml) runs on pull requests to `main`, pushes to `main` and manual dispatch. It performs application linting and tests, Terraform validation and mock tests, advisory Checkov scanning, application Helm linting and rendering, Docker build, Trivy scanning, non-root user verification and container smoke tests.

Checkov and Trivy reports are uploaded as workflow artifacts. Trivy blocks fixable HIGH and CRITICAL findings; unpatched findings remain visible for review. CI does not require AWS credentials.

### Continuous Delivery

[CD workflow](.github/workflows/cd.yml) is manually triggered. It is designed to verify successful CI for the selected main branch commit, rebuild and scan the image, authenticate using AWS OIDC, publish an immutable image tag to ECR and deploy through Helm using a VPC-connected runner. Helm atomic upgrades provide rollback on upgrade failure; the workflow also checks rollout status.

| GitHub Actions variable | Purpose |
|---|---|
| `AWS_REGION` | AWS region |
| `AWS_ECR_REPOSITORY` | ECR repository name |
| `AWS_EKS_CLUSTER_NAME` | Target cluster |
| `AWS_PUBLISH_ROLE_ARN` | Image publishing role |
| `AWS_DEPLOY_ROLE_ARN` | Deployment role |

Publishing variables must be available to the publish job; deployment variables must be available to the production deployment job. Configure the `production` GitHub environment to restrict deployment to authorized branches. Deployment requires a trusted self-hosted Linux x64 runner labeled `eks-deploy`, AWS CLI, Helm, kubectl, private EKS connectivity, a pre-created `sample-api` namespace and Metrics Server.

**Execution status:** CI passed on pull requests and main. Successful end-to-end AWS CD execution has not been performed. Local Helm deployment, rolling updates and rollback were verified separately.

## Monitoring and Alerting

Prometheus, Grafana and Alertmanager are deployed using kube-prometheus-stack (chart 94.5.0). A ServiceMonitor discovers application metrics, a version-controlled Grafana dashboard displays request rate, errors, latency and resource usage, and PrometheusRule defines application alerts.

Local validation included a controlled metrics scrape failure, alert firing, Alertmanager reception and recovery. This test demonstrates scrape monitoring, not an actual application outage or external notification delivery.

See the [monitoring runbook](docs/runbooks/monitoring-alerting.md) for installation, queries and troubleshooting.

## Centralized Logging

Grafana Alloy (chart 1.16.0) collects application container logs and forwards them to Loki (chart 7.7.0). Grafana provides centralized LogQL queries and JSON filtering. Collector RBAC is scoped to the application namespace.

See the [logging runbook](docs/runbooks/centralized-logging.md) for installation, datasource provisioning and verification.

## Security

Implemented controls include private EKS connectivity, scoped IAM roles, OIDC authentication, encrypted storage, Secrets Manager metadata, workload identity, non-root containers, read-only root filesystems, dropped capabilities, seccomp, namespace-scoped Alloy RBAC and vulnerability scanning.

Actual application secret values are not stored in Terraform or the repository. The sample application does not require secrets and does not implement runtime secret retrieval.

See [Security](docs/security.md) and the [security review](docs/security-review.md) for controls, residual findings and limitations. A passing CI run does not imply zero vulnerabilities.

## Validation Results

| Validation | Result |
|---|---|
| Application tests | 6 passed |
| Terraform mock-provider tests | 27 passed |
| Docker runtime and health checks | Passed |
| Local Kubernetes deployment, recovery and rollback | Verified |
| GitHub Actions CI | Passed |
| Metrics, dashboard and alert recovery | Verified locally |
| Centralized application logging | Verified locally |
| Alloy least-privilege configuration | Implemented; local verification reported |
| Live AWS provisioning and end-to-end CD | Not performed |

See [Validation Results](docs/validation.md) for the validation scope.

## Known Limitations

- AWS provisioning, IAM authorization, workload identity and production CD require live environment validation.
- Production observability configuration requires storage, capacity and security review; high availability and external alert delivery were not validated.
- Resource sizing, scaling thresholds and alert thresholds are initial baselines, not load-tested production targets. Automatic node scaling is not configured.
- Outstanding Checkov findings and unpatched container vulnerabilities require review before production use.
- Repository and environment protection settings must be verified against the available GitHub plan. Image retention must be coordinated with rollback requirements.

The project is an assessment implementation with production-oriented design choices, not a certified production-ready deployment.
