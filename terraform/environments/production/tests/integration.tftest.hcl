mock_provider "aws" {
  override_during = plan

  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "123456789012"
    }
  }

  mock_data "aws_iam_policy_document" {
    defaults = {
      json = <<-JSON
        {
          "Version": "2012-10-17",
          "Statement": []
        }
      JSON
    }
  }

  mock_resource "aws_subnet" {
    defaults = {
      id = "subnet-0123456789abcdef0"
    }
  }

  mock_resource "aws_eks_cluster" {
    defaults = {
      arn      = "arn:aws:eks:ap-south-1:123456789012:cluster/aws-devops-platform-production"
      endpoint = "https://mock-eks-cluster.example.com"
      status   = "ACTIVE"

      certificate_authority = [
        {
          data = "bW9jay1jZXJ0aWZpY2F0ZQ=="
        }
      ]

      identity = [
        {
          oidc = [
            {
              issuer = "https://oidc.eks.ap-south-1.amazonaws.com/id/MOCKOIDC1234567890"
            }
          ]
        }
      ]
    }
  }

  mock_resource "aws_ecr_repository" {
    defaults = {
      arn = "arn:aws:ecr:ap-south-1:123456789012:repository/aws-devops-platform-production"
    }
  }
}

variables {
  aws_region   = "ap-south-1"
  project_name = "aws-devops-platform"
  environment  = "production"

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

  kubernetes_version = "1.34"

  eks_admin_principal_arns = [
    "arn:aws:iam::123456789012:role/EKSAdministrator"
  ]

  github_repository  = "shashikant114s/aws-devops-platform"
  github_branch      = "main"
  github_environment = "production"

  application_namespace       = "sample-api"
  application_service_account = "sample-api"
}

run "verify_production_naming" {
  command = plan

  assert {
    condition = (
      output.ecr_repository_name ==
      "aws-devops-platform-production"
    )

    error_message = "Production ECR naming is incorrect."
  }

  assert {
    condition = (
      output.eks_cluster_name ==
      "aws-devops-platform-production"
    )

    error_message = "Production EKS naming is incorrect."
  }

  assert {
    condition = (
      output.application_secret_name ==
      "aws-devops-platform-production/application"
    )

    error_message = "Application secret naming is incorrect."
  }
}

run "verify_network_configuration" {
  command = plan

  assert {
    condition     = output.vpc_cidr == var.vpc_cidr
    error_message = "Production VPC CIDR is incorrect."
  }

  assert {
    condition     = length(output.availability_zones) == 2
    error_message = "Production must use two availability zones."
  }

  assert {
    condition     = length(output.private_subnet_ids) == 2
    error_message = "Production must contain two private subnets."
  }
}

run "verify_application_configuration" {
  command = plan

  assert {
    condition = (
      output.application_namespace ==
      var.application_namespace
    )

    error_message = "Application namespace configuration is inconsistent."
  }

  assert {
    condition = (
      output.eks_cluster_version ==
      var.kubernetes_version
    )

    error_message = "Kubernetes version configuration is inconsistent."
  }
}
