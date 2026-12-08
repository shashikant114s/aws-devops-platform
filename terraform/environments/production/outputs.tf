output "vpc_id" {
  description = "Production VPC ID"
  value       = module.vpc.vpc_id
}

output "vpc_cidr" {
  description = "Production VPC CIDR"
  value       = module.vpc.vpc_cidr
}

output "availability_zones" {
  description = "Production availability zones"
  value       = module.vpc.availability_zones
}

output "public_subnet_ids" {
  description = "Production public subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  description = "Production private subnet IDs"
  value       = module.vpc.private_subnet_ids
}

output "nat_gateway_ids" {
  description = "Production NAT Gateway IDs"
  value       = module.vpc.nat_gateway_ids
}

output "vpc_flow_log_group" {
  description = "CloudWatch log group for VPC Flow Logs"
  value       = module.vpc.flow_log_group_name
}

output "ecr_repository_name" {
  description = "Production ECR repository name"
  value       = module.ecr.repository_name
}

output "ecr_repository_arn" {
  description = "Production ECR repository ARN"
  value       = module.ecr.repository_arn
}

output "ecr_repository_url" {
  description = "Production ECR repository URL"
  value       = module.ecr.repository_url
}

output "ecr_registry_id" {
  description = "Production ECR registry account ID"
  value       = module.ecr.registry_id
}

output "eks_cluster_name" {
  description = "Production EKS cluster name"
  value       = module.eks.cluster_name
}

output "eks_cluster_arn" {
  description = "Production EKS cluster ARN"
  value       = module.eks.cluster_arn
}

output "eks_cluster_endpoint" {
  description = "Production Kubernetes API endpoint"
  value       = module.eks.cluster_endpoint
}

output "eks_cluster_version" {
  description = "Production Kubernetes version"
  value       = module.eks.cluster_version
}

output "eks_node_group_name" {
  description = "Production managed node group name"
  value       = module.eks.node_group_name
}

output "eks_node_role_arn" {
  description = "Production EKS worker node IAM role"
  value       = module.eks.node_role_arn
}

output "eks_control_plane_log_group" {
  description = "CloudWatch log group for EKS control plane"
  value       = module.eks.control_plane_log_group
}
