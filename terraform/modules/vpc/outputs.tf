output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.this.id
}

output "vpc_cidr" {
  description = "IPv4 CIDR block of the VPC"
  value       = aws_vpc.this.cidr_block
}

output "availability_zones" {
  description = "Availability zones used by the VPC"
  value       = keys(var.subnets)
}

output "public_subnet_ids" {
  description = "IDs of public subnets"
  value       = values(aws_subnet.public)[*].id
}

output "private_subnet_ids" {
  description = "IDs of private subnets"
  value       = values(aws_subnet.private)[*].id
}

output "public_subnet_ids_by_az" {
  description = "Public subnet IDs mapped by availability zone"

  value = {
    for az, subnet in aws_subnet.public :
    az => subnet.id
  }
}

output "private_subnet_ids_by_az" {
  description = "Private subnet IDs mapped by availability zone"

  value = {
    for az, subnet in aws_subnet.private :
    az => subnet.id
  }
}

output "nat_gateway_ids" {
  description = "NAT Gateway IDs mapped by availability zone"

  value = {
    for az, gateway in aws_nat_gateway.this :
    az => gateway.id
  }
}

output "flow_log_group_name" {
  description = "CloudWatch log group for VPC Flow Logs"

  value = var.enable_flow_logs ? aws_cloudwatch_log_group.flow_logs[0].name : null
}
