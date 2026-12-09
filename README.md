## Sample Application

The project includes a lightweight FastAPI application used to demonstrate containerization, deployment, monitoring, and CI/CD.

### Run locally

Requirements: Python 3.11 or later.

```powershell
cd app
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python -m uvicorn src.main:app --host 127.0.0.1 --port 8000
```

### API endpoints

| Endpoint | Description |
|---|---|
| `/` | Application overview |
| `/health/live` | Liveness check |
| `/health/ready` | Readiness check |
| `/api/v1/info` | Application information |
| `/metrics` | Prometheus metrics |
| `/docs` | Interactive API documentation |

### Configuration

The application supports the following environment variables:

| Variable | Default |
|---|---|
| `APP_NAME` | AWS DevOps Platform |
| `APP_VERSION` | 1.0.0 |
| `APP_ENV` | development |

Application request logs are written to stdout in JSON format.

### Testing

Run the following commands from the `app` directory with the virtual environment activated:

```powershell
python -m pip install -r requirements-dev.txt
python -m pytest -v
python -m ruff check src tests
python -m ruff format --check src tests
python -m pip check
```

All six application tests passed during local verification. One dependency deprecation warning remains in the test client.

## Docker Containerization

The application is packaged using a multi-stage Docker build with Python 3.11 and a Debian slim base image.

Runtime dependencies are pinned in `app/requirements.lock`. Development dependencies and test files are excluded from the production image.

### Build the image

Run the following command from the repository root:

```bash
docker build --pull -t aws-devops-platform:1.0.0 -f app/Dockerfile app
```

### Run the container

```bash
docker run -d --name devops-sample-api \
  -p 127.0.0.1:8080:8000 \
  --read-only \
  --tmpfs /tmp:rw,noexec,nosuid,size=64m \
  --cap-drop ALL \
  --security-opt no-new-privileges:true \
  --memory 256m \
  --cpus 0.5 \
  -e APP_ENV=local-docker \
  aws-devops-platform:1.0.0
```

The application is available at `http://localhost:8080`.

### Container verification

```bash
docker ps
docker inspect devops-sample-api --format '{{.State.Health.Status}}'
docker exec devops-sample-api id
docker logs devops-sample-api
docker stats --no-stream devops-sample-api
```

### Security controls

- Non-root container user (UID 10001).
- Read-only root filesystem.
- All Linux capabilities dropped.
- Privilege escalation restricted.
- CPU and memory limits.
- HTTP-based container health check.

The filesystem, capability, privilege and resource restrictions are applied through container runtime options.

### Local verification results

| Parameter | Result |
|---|---|
| Docker image size | 171 MB |
| Observed CPU usage | 0.12% |
| Observed memory usage | 48.16 MiB |
| Configured memory limit | 256 MiB |

These measurements were collected during local container verification and do not represent production load testing.

### Stop and remove the container

```bash
docker stop -t 10 devops-sample-api
docker rm devops-sample-api
```

## AWS Infrastructure

AWS infrastructure is defined using Terraform. The configuration is organized into reusable modules and a separate production environment.

### Requirements

- Terraform 1.10 or later (below 2.0).
- AWS provider 6.x.
- AWS credentials are required only for operations that access AWS.

The configuration was locally initialized using Terraform 1.13.3 and AWS provider 6.75.0.

### Directory structure

```text
terraform/
├── bootstrap/
├── modules/
└── environments/
    └── production/
```

The bootstrap configuration manages the S3 bucket required for Terraform remote state. The production environment will use reusable infrastructure modules.

### Remote state

Terraform uses an S3 backend with native state locking.

The bootstrap configuration includes:

- S3 bucket versioning.
- Server-side encryption.
- Public access blocking.
- Bucket owner enforced object ownership.
- HTTPS-only bucket policy.
- Protection against accidental bucket destruction through Terraform.

The production backend uses a partial configuration. An example configuration is provided in `terraform/environments/production/backend.hcl.example`.

### Local validation

The Terraform configuration can be initialized and validated without connecting to the remote state backend.

Run the following commands from the repository root:

```bash
terraform fmt -check -recursive terraform

terraform -chdir=terraform/bootstrap init -backend=false
terraform -chdir=terraform/bootstrap validate

terraform -chdir=terraform/environments/production init -backend=false
terraform -chdir=terraform/environments/production validate
```

Provider lock files are maintained in version control with checksums for Windows AMD64 and Linux AMD64.

### Deployment status

AWS resources have not been provisioned as part of this assessment. Local validation does not verify AWS permissions, service quotas or deployment behavior.

### VPC and Networking

The VPC module defines a two-availability-zone network for the production environment.

| Component | Configuration |
|---|---|
| Region | ap-south-1 |
| VPC CIDR | 10.0.0.0/16 |
| Public subnets | 2 |
| Private subnets | 2 |
| Internet Gateway | 1 |
| NAT Gateways | 1 per availability zone |
| VPC Flow Logs | CloudWatch Logs |
| Log retention | 30 days |

Public subnets are intended for internet-facing load balancers and NAT Gateways. Private subnets are intended for EKS worker nodes and application workloads.

Each private subnet uses a NAT Gateway in the same availability zone. Automatic public IP assignment is disabled for both public and private subnets.

Subnet discovery tags are configured for future AWS Load Balancer Controller integration.

VPC Flow Logs capture accepted and rejected network traffic. Log delivery uses a dedicated IAM role with restricted CloudWatch Logs permissions.

The network configuration is reusable through the Terraform VPC module. CIDR ranges, availability zones and Flow Logs settings are configurable through the production environment.

### VPC module tests

Terraform native tests use a mock AWS provider to verify the expected network topology and configuration without provisioning AWS resources.

```bash
terraform -chdir=terraform/modules/vpc init -backend=false
terraform -chdir=terraform/modules/vpc test
```

The tests cover subnet counts, NAT Gateway counts, private subnet configuration, DNS settings, Flow Logs configuration and rejection of single-availability-zone configurations.

The infrastructure has not been deployed to AWS. Network connectivity, IAM authorization and log delivery have not been verified against live AWS resources.

### Container Registry (Amazon ECR)

The ECR module defines a private container registry for application images.

| Configuration | Value |
|---|---|
| Repository | aws-devops-platform-production |
| Image tags | Immutable |
| Scan on push | Enabled |
| Encryption | AES256 |
| Maximum image count | 50 |
| Untagged image retention | 7 days |

The repository is configured with protection against accidental Terraform destruction and forced deletion of non-empty repositories.

Image lifecycle rules manage storage by expiring old and untagged images. Retention settings are configurable through the production environment.

Application images will use versioned tags associated with Git commits instead of the `latest` tag.

Registry access will be managed through IAM roles. The CI/CD role will publish images, while EKS worker nodes will receive image pull permissions.

### ECR module tests

Run the following commands from the repository root:

```bash
terraform -chdir=terraform/modules/ecr init -backend=false
terraform -chdir=terraform/modules/ecr validate
terraform -chdir=terraform/modules/ecr test
```

The tests use a mock AWS provider to verify repository security settings, lifecycle configuration and input validation.

No AWS resources have been provisioned. Registry authentication, image publishing, vulnerability scanning and image expiration have not been verified against live AWS services.

Image retention must be coordinated with deployment and rollback requirements before production use.

All four ECR module tests passed during local verification.

### Kubernetes Infrastructure (Amazon EKS)

The EKS module defines a managed Kubernetes cluster with a managed EC2 node group in private subnets across two availability zones.

| Configuration | Value |
|---|---|
| Kubernetes version | 1.34 (configurable) |
| Worker instance type | t3.large |
| Node operating system | Amazon Linux 2023 |
| Capacity type | On-demand |
| Minimum nodes | 2 |
| Desired nodes | 2 |
| Maximum nodes | 4 |
| Root volume | 30 GiB encrypted gp3 |
| API endpoint | Private by default |
| Control plane logging | All five log types |
| Log retention | 30 days |

The cluster uses dedicated IAM roles for the control plane, worker nodes, VPC CNI and EBS CSI driver.

Worker nodes use IAM-based ECR image pull permissions. IMDSv2 is required, and root volumes are encrypted.

Cluster administration is managed through explicit EKS access entries. Implicit cluster creator administrator permissions are disabled.

#### Managed add-ons

- Amazon VPC CNI
- CoreDNS
- kube-proxy
- Amazon EBS CSI driver
- EKS Pod Identity Agent

Pod Identity provides dedicated AWS permissions to the VPC CNI and EBS CSI workloads.

#### Cluster access

The Kubernetes API endpoint is private by default. Administrative and deployment operations require network connectivity to the VPC and appropriate IAM and Kubernetes authorization.

The planned CI/CD deployment job requires a VPC-connected runner.

#### EKS module tests

```bash
terraform -chdir=terraform/modules/eks init -backend=false
terraform -chdir=terraform/modules/eks validate
terraform -chdir=terraform/modules/eks test
```

The tests use a mock AWS provider to verify cluster security, node configuration, managed add-ons and input validation.

#### Deployment considerations

AWS resources have not been provisioned. Cluster creation, node registration, add-on compatibility, system-image registry access and IAM authorization have not been verified against live AWS services.

Node capacity and scaling limits are initial configuration values rather than load-tested production sizing. Automatic workload-driven node scaling is not configured.

Before deployment, verify the Kubernetes version, pin compatible add-on versions and configure authorized administrator access and private network connectivity.

### IAM and GitHub Actions Authentication

GitHub Actions uses AWS IAM OpenID Connect (OIDC) federation instead of permanent AWS access keys.

Separate IAM roles are configured for image publishing and application deployment.

| Role | Access |
|---|---|
| CI publishing role | Application ECR repository |
| CD deployment role | EKS cluster discovery and application namespace |
| Application role | Application-specific Secrets Manager secret |

The CI role trust policy is restricted to the configured GitHub repository and main branch. The CD role trust policy is restricted to the production GitHub environment.

Deployment access uses EKS access entries and a namespace-scoped access policy.

The production GitHub environment must restrict authorized deployment branches. Deployment also requires a runner with network connectivity to the private EKS API endpoint.

An existing GitHub OIDC provider can be reused if one is already configured in the AWS account.

### Secrets Management

AWS Secrets Manager is used to define application-specific secret storage.

The Terraform configuration manages secret metadata, recovery settings, IAM permissions and an EKS Pod Identity association. Actual secret values are not included in the repository or Terraform configuration.

The application identity is restricted to the following Kubernetes resources:

- Namespace: `sample-api`
- Service account: `sample-api`

The application IAM role has read-only access to its designated secret.

Secret values must be populated separately by an authorized operator. The current sample application does not require runtime secrets, and secret retrieval or injection has not been implemented.

### IAM and Secrets module tests

```bash
terraform -chdir=terraform/modules/iam init -backend=false
terraform -chdir=terraform/modules/iam test

terraform -chdir=terraform/modules/secrets init -backend=false
terraform -chdir=terraform/modules/secrets test
```

The tests use mock AWS providers to verify OIDC trust restrictions, repository-scoped permissions, namespace-scoped deployment access, secret recovery settings and workload identity configuration.

Live AWS authentication, IAM authorization and secret retrieval have not been tested.

### Terraform Validation

The infrastructure is organized into five reusable modules and a production root module. Remote state infrastructure is managed through a separate bootstrap configuration.

| Module | Responsibility |
|---|---|
| VPC | Networking, routing and network visibility |
| ECR | Private container registry |
| EKS | Kubernetes cluster and managed worker nodes |
| IAM | GitHub OIDC and CI/CD access |
| Secrets | Secret storage and application workload identity |

#### Local verification

Run the validation script from the repository root:

```bash
bash scripts/validate-terraform.sh
```

Windows PowerShell:

```powershell
.\scripts\validate-terraform.ps1
```

The scripts check Terraform formatting, initialize providers without connecting to the remote backend, validate configurations and execute mock-provider tests.

#### Infrastructure security scanning

Checkov is used to identify potential security misconfigurations in the Terraform configuration.

```bash
checkov --directory terraform --framework terraform --compact
```

Security findings must be reviewed and either resolved or documented with an explicit justification.

#### Deployment

See the [Terraform deployment runbook](docs/runbooks/terraform-deployment.md) for provisioning instructions and prerequisites.

#### Verification scope

No live AWS infrastructure has been provisioned as part of this assessment.

Local validation and mock-provider tests verify configuration structure and selected architectural assertions. They do not guarantee successful AWS provisioning, runtime connectivity, service compatibility or IAM authorization.

## Kubernetes Deployment

The application is packaged as a Helm chart for local Kubernetes testing and AWS EKS deployment.

### Chart features

- Configurable container image and environment settings
- Kubernetes Deployment and ClusterIP Service
- Startup, liveness and readiness probes
- CPU and memory requests and limits
- Non-root container execution and read-only root filesystem
- Horizontal Pod Autoscaler
- Pod Disruption Budget
- Rolling updates and Helm rollback support
- ConfigMap-based application configuration

### Local deployment

Prerequisites: Docker, Minikube, kubectl and Helm.

```bash
minikube start -p devops-assessment \
  --driver=docker \
  --cpus=2 \
  --memory=4096 \
  --kubernetes-version=v1.34.1

minikube addons enable metrics-server -p devops-assessment

docker build -t aws-devops-platform:1.0.0 \
  -f app/Dockerfile app

minikube image load aws-devops-platform:1.0.0 \
  -p devops-assessment
```

Validate the chart:

```bash
helm lint ./helm/sample-api \
  -f ./helm/sample-api/values-local.yaml
```

Deploy the application:

```bash
helm upgrade --install sample-api ./helm/sample-api \
  --kube-context devops-assessment \
  --namespace sample-api \
  --create-namespace \
  -f ./helm/sample-api/values-local.yaml \
  --atomic --wait --timeout 5m
```

Verify resources:

```bash
kubectl --context devops-assessment get all -n sample-api
```

Access the application:

```bash
kubectl --context devops-assessment \
  port-forward service/sample-api 8080:80 -n sample-api
```

Application endpoints are available at `http://localhost:8080`.

### Production configuration

The production values file enables autoscaling and production environment settings. The CI/CD pipeline supplies the ECR image repository and image tag during deployment.

Production deployment requires an accessible EKS cluster, authorized deployment identity, application namespace and Metrics Server.

### Verification scope

Local verification covers Helm rendering, Kubernetes deployment, application health, container security, pod recovery, rolling updates and rollback.

AWS EKS deployment and workload identity integration require live environment verification. Resource sizing and autoscaling thresholds are initial configuration values and have not been validated through production load testing.

### Container Security Scanning

Trivy scans container images for high and critical vulnerabilities in operating system packages and application dependencies.

The CI workflow generates a complete vulnerability report and blocks builds containing high or critical vulnerabilities with available fixes.

Unpatched vulnerabilities remain visible in the security report and require review before production deployment.

Security improvements implemented:

- Removed unnecessary Python packaging tools from the runtime image.
- Migrated the base image from Debian Bookworm to Debian Trixie.
- Applied available operating system package updates.
- Retained non-root execution and read-only filesystem support.

The latest scan reported 47 high-severity and zero critical vulnerabilities in Debian packages. No high or critical vulnerabilities were reported in the scanned Python dependencies.

Outstanding operating system vulnerabilities require periodic review and remediation when upstream patches become available.

## Monitoring and Alerting

The platform uses Prometheus, Grafana and Alertmanager through kube-prometheus-stack.

- Kubernetes infrastructure and application metrics collection.
- Automatic application discovery using ServiceMonitor.
- Version-controlled Grafana dashboards provisioned through Kustomize.
- Application availability, error rate, latency and replica availability alerts.
- Separate local and production monitoring configurations.

The monitoring stack was validated locally using Minikube, including a controlled scrape failure and alert recovery test.

Production monitoring configuration is provided but has not been deployed to AWS.

For deployment and troubleshooting instructions, see the [Monitoring and Alerting Runbook](docs/runbooks/monitoring-alerting.md).

## Centralized Logging

The platform uses Grafana Alloy and Loki to collect and query structured application logs.

- Kubernetes-native log discovery and collection.
- Centralized logs from multiple application replicas.
- JSON parsing and filtering using LogQL.
- Automatic Loki datasource provisioning in Grafana.
- Configurable retention and persistent storage.

The logging pipeline was validated locally using Minikube. Production configuration is provided but has not been deployed to AWS.

See the [Centralized Logging Runbook](docs/runbooks/centralized-logging.md) for deployment and troubleshooting instructions.

## Security

Security controls, scanning policies and known limitations
are documented in [Security](docs/security.md).