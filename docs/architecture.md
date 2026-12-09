# Platform Architecture

## Overview

This project demonstrates an AWS-based DevOps platform covering infrastructure provisioning, application containerization, Kubernetes deployment, CI/CD, monitoring, centralized logging and security.

A lightweight FastAPI application is used as the workload to demonstrate the platform capabilities.

## Technology Stack

| Layer | Technology |
|---|---|
| Cloud infrastructure | AWS |
| Infrastructure as Code | Terraform |
| Application | Python, FastAPI |
| Containerization | Docker |
| Container registry | Amazon ECR |
| Container orchestration | Amazon EKS |
| Deployment packaging | Helm |
| CI/CD | GitHub Actions |
| Monitoring | Prometheus |
| Visualization | Grafana |
| Alerting | Alertmanager |
| Centralized logging | Loki |
| Log collection | Grafana Alloy |
| Secrets management | AWS Secrets Manager |
| Security scanning | Trivy, Checkov |
| Local validation | Minikube |

## AWS Infrastructure

```mermaid
flowchart TB
    GH[GitHub Actions]
    IAM[GitHub OIDC and IAM Roles]
    ECR[Amazon ECR]
    STATE[S3 Terraform State]
    SECRETS[AWS Secrets Manager]
    CW[Amazon CloudWatch]

    GH -->|OIDC authentication| IAM
    IAM -->|Image publishing| ECR

    subgraph AWS[AWS ap-south-1]
        EKS[EKS Managed Control Plane - Private API]

        subgraph VPC[VPC 10.0.0.0/16]
            IGW[Internet Gateway]
            RUNNER[VPC-connected CD Runner]

            subgraph AZA[Availability Zone A]
                PUBA[Public Subnet A]
                NATA[NAT Gateway A]
                PRIVA[Private Subnet A]
                NODEA[EKS Worker Nodes]
                PUBA --- NATA
                PRIVA --- NODEA
                PRIVA --> NATA
            end

            subgraph AZB[Availability Zone B]
                PUBB[Public Subnet B]
                NATB[NAT Gateway B]
                PRIVB[Private Subnet B]
                NODEB[EKS Worker Nodes]
                PUBB --- NATB
                PRIVB --- NODEB
                PRIVB --> NATB
            end

            NATA --> IGW
            NATB --> IGW
            RUNNER -->|Private API access| EKS
        end

        EKS --- NODEA
        EKS --- NODEB
    end

    GH -->|Deployment job| RUNNER
    NODEA -->|Pull image| ECR
    NODEB -->|Pull image| ECR
    NODEA -.->|Workload identity| SECRETS
    NODEB -.->|Workload identity| SECRETS
    EKS -->|Control plane logs| CW
    VPC -->|Flow logs| CW
```

### Infrastructure Design

- A dedicated VPC spans two availability zones.
- Public subnets host NAT gateways for private subnet outbound connectivity.
- EKS managed worker nodes run in private subnets.
- The EKS API endpoint is private.
- Amazon ECR stores immutable container images.
- Terraform state is stored in an encrypted, versioned S3 bucket with state locking.
- EKS control plane logs and VPC flow logs are sent to CloudWatch.
- AWS Secrets Manager and EKS Pod Identity provide the foundation for workload secret access.

The deployment runner requires private network connectivity to the EKS API. Runner provisioning is an operational prerequisite.

## CI/CD Architecture

```mermaid
flowchart TD
    DEV[Developer] --> PR[Pull Request]
    PR --> CI[Continuous Integration]

    CI --> APP[Application Lint and Tests]
    CI --> TF[Terraform Validation and Tests]
    CI --> CHECKOV[Checkov Security Report]
    CI --> HELM[Helm Validation]
    CI --> DOCKER[Container Build and Trivy Scan]

    APP --> GATE{Required Checks Passed}
    TF --> GATE
    CHECKOV --> GATE
    HELM --> GATE
    DOCKER --> GATE

    GATE -->|No| FIX[Fix Issues]
    FIX --> PR

    GATE -->|Yes| MAIN[Merge to Main]
    MAIN --> MAINCI[Main Branch CI]
    MAINCI --> CD[Manual CD Trigger]
    CD --> VERIFY[Verify Successful CI for Commit]
    VERIFY --> OIDC[AWS OIDC Authentication]
    OIDC --> ECR[Publish Immutable Image to ECR]
    ECR --> RUNNER[Private Network Deployment Runner]
    RUNNER --> DEPLOY[Helm Upgrade]
    DEPLOY --> HEALTH{Rollout Successful}
    HEALTH -->|Yes| READY[Deployment Complete]
    HEALTH -->|No| ROLLBACK[Helm Atomic Rollback]
```

The CI pipeline validates application code, infrastructure code, Helm templates and container images without requiring AWS credentials.

Checkov findings are advisory. Trivy blocks fixable HIGH and CRITICAL vulnerabilities while reporting unresolved vulnerabilities.

The CD workflow uses separate publishing and deployment IAM roles. AWS authentication is handled through GitHub Actions OIDC rather than static access keys.

## Kubernetes Deployment

```mermaid
flowchart TD
    CLIENT[Internal Client or Port Forward]
    SERVICE[ClusterIP Service]
    DEPLOY[Application Deployment]
    POD1[Application Pod 1]
    POD2[Application Pod 2]
    HPA[Horizontal Pod Autoscaler]
    PDB[Pod Disruption Budget]
    CONFIG[ConfigMap]
    SA[ServiceAccount]

    CLIENT --> SERVICE
    SERVICE --> POD1
    SERVICE --> POD2
    DEPLOY --> POD1
    DEPLOY --> POD2
    HPA --> DEPLOY
    PDB -.-> POD1
    PDB -.-> POD2
    CONFIG --> POD1
    CONFIG --> POD2
    SA -.-> POD1
    SA -.-> POD2
```

The application runs with two initial replicas, health probes, resource requests and limits, a non-root runtime, a read-only root filesystem and restricted Linux capabilities.

Horizontal Pod Autoscaling and a Pod Disruption Budget are configured. Resource sizing and scaling thresholds are initial baselines rather than load-tested production capacity.

## Observability Architecture

```mermaid
flowchart LR
    subgraph APP[Application Namespace]
        P1[Application Pod 1]
        P2[Application Pod 2]
        SVC[Application Service]
        SVC --> P1
        SVC --> P2
    end

    subgraph MON[Monitoring Namespace]
        SM[ServiceMonitor]
        PROM[Prometheus]
        RULE[PrometheusRule]
        ALERT[Alertmanager]
        GRAF[Grafana]

        SM -.->|Target discovery| PROM
        RULE -.->|Alert definitions| PROM
        PROM --> ALERT
        GRAF -->|Metrics queries| PROM
    end

    subgraph LOG[Logging Namespace]
        ALLOY[Grafana Alloy]
        LOKI[Loki]
        ALLOY -->|Log ingestion| LOKI
    end

    SM -.-> SVC
    PROM -->|Scrape metrics| P1
    PROM -->|Scrape metrics| P2
    P1 -->|Container logs| ALLOY
    P2 -->|Container logs| ALLOY
    GRAF -->|LogQL queries| LOKI
```

Prometheus collects application and Kubernetes metrics. Grafana provides dashboards, and Alertmanager receives alerts generated by Prometheus.

Grafana Alloy collects structured application logs using namespace-scoped Kubernetes RBAC. Loki stores the logs and Grafana provides centralized querying through LogQL.

## Key Design Decisions

| Decision | Reason |
|---|---|
| Modular Terraform | Reusable infrastructure components |
| Private EKS endpoint | Reduced public API exposure |
| GitHub Actions OIDC | Avoid long-lived AWS credentials |
| Helm deployment | Reusable and environment-specific configuration |
| Immutable image tags | Traceable deployment artifacts |
| Prometheus and Grafana | Kubernetes-native monitoring |
| Loki and Alloy | Centralized logging with existing Grafana integration |
| Namespace-scoped collector RBAC | Least-privilege log collection |
| Minikube validation | Validate Kubernetes functionality without AWS deployment costs |

## Validation Scope

The application, Docker container, Kubernetes deployment, monitoring, alerting and logging pipeline were validated locally.

Terraform configuration validation and automated mock tests were completed. GitHub Actions CI was executed successfully.

Actual AWS provisioning, production deployment, external alert delivery and production capacity testing were not performed.

Production configurations are provided as implementation baselines and require environment-specific validation and security hardening before operational use.

See [Security](security.md) for security controls and known limitations.