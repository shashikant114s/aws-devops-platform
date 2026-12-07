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
