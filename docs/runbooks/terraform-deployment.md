# Terraform Deployment Runbook

## Overview

This runbook describes the intended AWS infrastructure provisioning process. The infrastructure has not been deployed as part of the technical assessment.

Provisioning AWS resources may incur charges.

## Prerequisites

- Terraform 1.10 or later, below version 2.0
- AWS CLI
- Authorized AWS provisioning identity
- Existing IAM principal for EKS administration
- Globally unique S3 state bucket name
- Supported EKS Kubernetes version
- Compatible EKS managed add-on versions
- Network connectivity to the private EKS API endpoint
- Sufficient AWS service quotas

## 1. Verify AWS identity

```bash
aws sts get-caller-identity
```

Confirm the target AWS account and region before continuing.

## 2. Bootstrap remote state

```bash
cd terraform/bootstrap

cp terraform.tfvars.example terraform.tfvars
```

Configure a globally unique state bucket name.

```bash
terraform init
terraform validate
terraform plan -out=bootstrap.tfplan
```

Review the plan before applying.

```bash
terraform apply bootstrap.tfplan
```

Record the state bucket name from Terraform outputs.

The bootstrap state must be securely preserved because it manages the production remote state infrastructure.

## 3. Configure the production environment

```bash
cd ../environments/production

cp backend.hcl.example backend.hcl
cp terraform.tfvars.example terraform.tfvars
```

Update the backend configuration with the actual state bucket name.

Configure the production variables, including:

- AWS region
- Availability zones and subnet CIDRs
- EKS administrator IAM principal ARN
- Kubernetes version
- GitHub repository
- Existing GitHub OIDC provider ARN, if applicable

Do not include secret values in Terraform variable files.

## 4. Initialize and review infrastructure

```bash
terraform init -backend-config=backend.hcl

terraform validate

terraform plan -out=production.tfplan
```

Review all planned resources, IAM permissions, networking configuration and expected costs.

Verify EKS add-on compatibility and node image access before approving deployment.

## 5. Provision infrastructure

After authorized approval:

```bash
terraform apply production.tfplan
```

## 6. Verify infrastructure outputs

```bash
terraform output
```

Record the ECR repository URL, EKS cluster name, CI/CD IAM role ARNs and application namespace.

## 7. Configure Kubernetes access

Run from an authorized VPC-connected environment:

```bash
aws eks update-kubeconfig \
  --region ap-south-1 \
  --name aws-devops-platform-production

kubectl get nodes

kubectl get pods -n kube-system
```

Verify node readiness and managed add-on health.

## 8. Post-provisioning requirements

- Configure GitHub Actions repository variables.
- Restrict production environment deployment branches.
- Configure a trusted VPC-connected deployment runner.
- Bootstrap the application namespace and required cluster-level resources.
- Configure observability infrastructure.
- Populate application secrets only when required.
- Verify IAM permissions and network connectivity.

## Security considerations

- Do not commit Terraform state, plan files or real environment configuration.
- Do not store permanent AWS access keys in GitHub.
- Keep the Kubernetes API private unless explicitly approved.
- Review IAM permissions before provisioning.
- Coordinate ECR image retention with rollback requirements.
- Preserve remote state and provider lock files.

## Destruction and recovery

The state bucket, ECR repository, EKS cluster and application secret have Terraform destruction protection.

Infrastructure removal requires a separately reviewed decommissioning procedure. Do not disable destruction protection without authorization.

## Verification status

The deployment commands in this runbook describe the intended provisioning workflow. Live AWS resource creation, networking, authentication, node registration and secret retrieval have not been verified.