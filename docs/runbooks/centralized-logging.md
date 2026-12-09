# Centralized Logging Runbook

## Overview

The platform uses Grafana Alloy and Loki for centralized application logging. Alloy collects Kubernetes container logs from the `sample-api` namespace and forwards them to Loki. Logs are queried through the existing Grafana instance.

Alloy uses a dedicated ServiceAccount and namespace-scoped RBAC to restrict pod discovery and container log access to the application namespace.

## Component Versions

| Component | Helm chart | Application |
|---|---|---|
| Loki | 7.7.0 | 3.6.20 |
| Alloy | 1.16.0 | v1.22.0 |

## Local Deployment

### Loki Installation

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
```

### Alloy RBAC Configuration

Ensure the `sample-api` namespace exists before applying the RBAC resources.

Apply the dedicated ServiceAccount, Role and RoleBinding before installing Alloy:

```powershell
kubectl --context devops-assessment apply `
    -f observability/logging/alloy-rbac.yaml
```

The Alloy Helm values must reference the dedicated ServiceAccount and disable automatic creation of cluster-wide RBAC resources. Pod discovery must be restricted to the `sample-api` namespace.

### Alloy Installation

```powershell
helm upgrade --install alloy grafana/alloy `
    --version 1.16.0 `
    --kube-context devops-assessment `
    --namespace logging `
    -f observability/logging/alloy-values.yaml `
    --wait --timeout 5m
```

### Grafana Datasource Provisioning

```powershell
kubectl --context devops-assessment apply `
    -f observability/logging/grafana-datasource.yaml
```

The Loki datasource uses the Kubernetes internal service URL:

```text
http://loki.logging.svc.cluster.local:3100
```

## Access

Start Grafana port forwarding in a dedicated terminal:

```powershell
kubectl --context devops-assessment port-forward `
    -n monitoring svc/monitoring-grafana 3000:80
```

Open http://localhost:3000, sign in, navigate to Explore and select the Loki datasource.

For direct Loki API troubleshooting, optionally start port forwarding in another terminal:

```powershell
kubectl --context devops-assessment port-forward `
    -n logging svc/loki 3100:3100
```

```powershell
Invoke-RestMethod http://localhost:3100/ready
```

Loki port forwarding is not required for Grafana-to-Loki communication. Keep port-forwarding terminals running while accessing the services. Press Ctrl+C to stop them.

## RBAC Verification

Confirm the ServiceAccount used by the Alloy deployment:

```powershell
$AlloyServiceAccount = kubectl --context devops-assessment get deployment alloy `
    -n logging -o jsonpath='{.spec.template.spec.serviceAccountName}'

$AlloyIdentity = "system:serviceaccount:logging:$AlloyServiceAccount"
```

Run the following checks using an identity authorized to impersonate the ServiceAccount.

### Authorized Access

```powershell
kubectl --context devops-assessment auth can-i get pods `
    -n sample-api --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i list pods `
    -n sample-api --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i watch pods `
    -n sample-api --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i get pods `
    --subresource=log -n sample-api --as=$AlloyIdentity
```

Expected result: `yes` for each check.

### Unauthorized Access

```powershell
kubectl --context devops-assessment auth can-i list pods `
    -n monitoring --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i get pods `
    --subresource=log -n monitoring --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i get secrets `
    -n sample-api --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i list secrets `
    -n sample-api --as=$AlloyIdentity

kubectl --context devops-assessment auth can-i list pods `
    --all-namespaces --as=$AlloyIdentity
```

Expected result: `no` for each check.

Review the effective RoleBindings and ClusterRoleBindings for additional grants. Repeat namespace-specific denial checks for other relevant namespaces before claiming cluster-wide isolation.

## Log Queries

In Grafana Explore, select Loki, switch to Code mode, select an appropriate time range and run the following queries.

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

kubectl --context devops-assessment get role,rolebinding -n sample-api

kubectl --context devops-assessment get endpointslices `
    -n logging -l kubernetes.io/service-name=loki
```

Check Alloy discovery, Kubernetes permissions, Loki readiness, persistent storage and datasource connectivity. Investigate authorization errors in Alloy logs and confirm that the configured ServiceAccount matches the RBAC binding.

## Validation

Centralized log collection, JSON parsing, Grafana datasource integration and log queries from both application replicas were verified locally on Minikube.

After applying namespace-scoped RBAC, complete the authorization checks above and verify fresh application log ingestion. With the sample API port-forwarded to local port 8082, generate test traffic:

```powershell
1..100 | ForEach-Object {
    Invoke-RestMethod http://localhost:8082/api/v1/info | Out-Null
    Start-Sleep -Milliseconds 100
}
```

Query `{namespace="sample-api"}` in Grafana Explore using the last 15 minutes and confirm that new application logs are available.

RBAC validation is complete only when required permissions are allowed, unauthorized permissions are denied, and fresh application log ingestion remains functional. Record the actual results before marking this security limitation resolved.

## Production Considerations

The production override configuration provides seven-day retention and EBS-backed persistent storage. It requires an operational EBS CSI driver and a gp3 StorageClass.

Apply the base Loki values followed by the production override values.

The single-replica deployment is not highly available. Loki authentication is disabled in the baseline configuration and requires appropriate access controls before production use.

S3-backed storage, high availability and authenticated access are future production hardening considerations. Namespace-scoped collector permissions must be verified before production use.

Actual AWS deployment has not been performed.
