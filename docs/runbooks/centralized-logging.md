# Centralized Logging Runbook

## Overview

The platform uses Grafana Alloy and Loki for centralized application logging. Alloy collects Kubernetes container logs from the sample-api namespace and forwards them to Loki. Logs are queried through the existing Grafana instance.

## Component Versions

| Component | Helm chart | Application |
|---|---|---|
| Loki | 7.7.0 | 3.6.20 |
| Alloy | 1.16.0 | v1.22.0 |

## Local Deployment

```powershell
helm repo add grafana https://grafana.github.io/helm-charts
helm repo update grafana

helm upgrade --install loki grafana/loki `
    --version 7.7.0 `
    --kube-context devops-assessment `
    --namespace logging `
    --create-namespace `
    -f observability/logging/loki-values-local.yaml `
    --wait --timeout 5m

helm upgrade --install alloy grafana/alloy `
    --version 1.16.0 `
    --kube-context devops-assessment `
    --namespace logging `
    -f observability/logging/alloy-values.yaml `
    --wait --timeout 5m

kubectl --context devops-assessment apply `
    -f observability/logging/grafana-datasource.yaml
```

## Log Queries

All application logs:

```logql
{namespace="sample-api"}
```

Structured application logs:

```logql
{namespace="sample-api"} | json
```

HTTP server errors:

```logql
{namespace="sample-api"} | json | status_code >= 500 | __error__=""
```

Log volume by pod:

```logql
sum by (pod) (
  count_over_time({namespace="sample-api"}[5m])
)
```

## Troubleshooting

```powershell
kubectl --context devops-assessment get pods,svc,pvc -n logging

kubectl --context devops-assessment logs deployment/alloy -n logging -c alloy --tail=100

kubectl --context devops-assessment logs statefulset/loki -n logging --tail=100
```

Check Alloy discovery, Kubernetes permissions, Loki readiness, persistent storage and datasource connectivity.

## Validation

Centralized log collection, JSON parsing, Grafana datasource integration and log queries from both application replicas were verified locally on Minikube.

## Production Considerations

The production override configuration provides seven-day retention and EBS-backed persistent storage. It requires an operational EBS CSI driver and a gp3 StorageClass.

Apply the base Loki values followed by the production override values.

The single-replica deployment is not highly available. Loki authentication is disabled in the baseline configuration and requires appropriate access controls before production use.

S3-backed storage, high availability, restricted collector permissions and authenticated access are future production hardening considerations.

Actual AWS deployment has not been performed.