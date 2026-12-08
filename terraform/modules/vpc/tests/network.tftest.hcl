mock_provider "aws" {
  override_during = plan
  mock_data "aws_iam_policy_document" {
    defaults = {
      json = <<-JSON
        {
          "Version": "2012-10-17",
          "Statement": [
            {
              "Effect": "Allow",
              "Principal": {
                "Service": "vpc-flow-logs.amazonaws.com"
              },
              "Action": "sts:AssumeRole"
            }
          ]
        }
      JSON
    }
  }
}

variables {
  name     = "test-vpc"
  vpc_cidr = "10.0.0.0/16"

  subnets = {
    "ap-south-1a" = {
      public_cidr  = "10.0.1.0/24"
      private_cidr = "10.0.11.0/24"
    }

    "ap-south-1b" = {
      public_cidr  = "10.0.2.0/24"
      private_cidr = "10.0.12.0/24"
    }
  }

  enable_flow_logs = false
}

run "verify_network_topology" {
  command = plan

  assert {
    condition     = length(aws_subnet.public) == 2
    error_message = "Two public subnets must be configured."
  }

  assert {
    condition     = length(aws_subnet.private) == 2
    error_message = "Two private subnets must be configured."
  }

  assert {
    condition     = length(aws_nat_gateway.this) == 2
    error_message = "Each availability zone must have a NAT Gateway."
  }

  assert {
    condition     = length(aws_route_table.private) == 2
    error_message = "Each availability zone must have a private route table."
  }

  assert {
    condition = alltrue([
      for subnet in aws_subnet.private :
      subnet.map_public_ip_on_launch == false
    ])

    error_message = "Private subnets must not assign public IP addresses."
  }

  assert {
    condition = (
      aws_vpc.this.enable_dns_support &&
      aws_vpc.this.enable_dns_hostnames
    )

    error_message = "VPC DNS support and hostnames must be enabled."
  }

  assert {
    condition     = length(aws_flow_log.this) == 0
    error_message = "Flow Logs must be disabled when explicitly configured."
  }
}

run "verify_flow_logs_enabled" {
  command = plan

  variables {
    enable_flow_logs = true
  }

  assert {
    condition     = length(aws_flow_log.this) == 1
    error_message = "VPC Flow Logs must be enabled."
  }

  assert {
    condition     = aws_flow_log.this[0].traffic_type == "ALL"
    error_message = "Flow Logs must capture accepted and rejected traffic."
  }

  assert {
    condition     = aws_cloudwatch_log_group.flow_logs[0].retention_in_days == 30
    error_message = "Default log retention must be 30 days."
  }
}

run "reject_single_availability_zone" {
  command = plan

  variables {
    subnets = {
      "ap-south-1a" = {
        public_cidr  = "10.0.1.0/24"
        private_cidr = "10.0.11.0/24"
      }
    }
  }

  expect_failures = [
    var.subnets
  ]
}

run "verify_default_security_group" {
  command = apply

  assert {
    condition     = length(aws_default_security_group.this.ingress) == 0
    error_message = "Default security group must not allow inbound traffic."
  }

  assert {
    condition     = length(aws_default_security_group.this.egress) == 0
    error_message = "Default security group must not allow outbound traffic."
  }
}
