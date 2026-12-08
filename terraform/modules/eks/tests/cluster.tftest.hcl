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

  mock_resource "aws_eks_cluster" {
    defaults = {
      arn      = "arn:aws:eks:ap-south-1:123456789012:cluster/aws-devops-platform-test"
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
}
variables {
  cluster_name       = "aws-devops-platform-test"
  kubernetes_version = "1.34"

  private_subnet_ids = [
    "subnet-0123456789abcdef0",
    "subnet-0123456789abcdef1"
  ]

  admin_principal_arns = [
    "arn:aws:iam::123456789012:role/EKSAdministrator"
  ]
}

run "verify_cluster_security" {
  command = plan

  assert {
    condition = (
      aws_eks_cluster.this.vpc_config[0].endpoint_private_access
    )

    error_message = "Private API access must be enabled."
  }

  assert {
    condition = (
      !aws_eks_cluster.this.vpc_config[0].endpoint_public_access
    )

    error_message = "Public API access must be disabled by default."
  }

  assert {
    condition = (
      aws_eks_cluster.this.access_config[0].authentication_mode == "API"
    )

    error_message = "EKS access entry authentication must be enabled."
  }

  assert {
    condition = (
      !aws_eks_cluster.this.access_config[0].bootstrap_cluster_creator_admin_permissions
    )

    error_message = "Implicit cluster creator administrator access must be disabled."
  }

  assert {
    condition = (
      length(aws_eks_cluster.this.enabled_cluster_log_types) == 5
    )

    error_message = "All five control plane log types must be enabled."
  }
}

run "verify_node_group" {
  command = plan

  assert {
    condition = (
      aws_eks_node_group.this.scaling_config[0].min_size == 2 &&
      aws_eks_node_group.this.scaling_config[0].desired_size == 2 &&
      aws_eks_node_group.this.scaling_config[0].max_size == 4
    )

    error_message = "Default node scaling configuration is incorrect."
  }

  assert {
    condition = (
      aws_eks_node_group.this.capacity_type == "ON_DEMAND"
    )

    error_message = "The baseline node group must use on-demand instances."
  }

  assert {
    condition = (
      aws_launch_template.node.metadata_options[0].http_tokens == "required"
    )

    error_message = "IMDSv2 must be required."
  }

  assert {
    condition = alltrue([
      for mapping in aws_launch_template.node.block_device_mappings :
      alltrue([
        for volume in mapping.ebs :
        volume.encrypted
      ])
    ])

    error_message = "Worker node volumes must be encrypted."
  }
}

run "verify_managed_addons" {
  command = plan

  assert {
    condition     = aws_eks_addon.vpc_cni.addon_name == "vpc-cni"
    error_message = "VPC CNI must be configured."
  }

  assert {
    condition     = aws_eks_addon.coredns.addon_name == "coredns"
    error_message = "CoreDNS must be configured."
  }

  assert {
    condition     = aws_eks_addon.kube_proxy.addon_name == "kube-proxy"
    error_message = "kube-proxy must be configured."
  }

  assert {
    condition     = aws_eks_addon.ebs_csi.addon_name == "aws-ebs-csi-driver"
    error_message = "EBS CSI driver must be configured."
  }

  assert {
    condition     = aws_eks_addon.pod_identity_agent.addon_name == "eks-pod-identity-agent"
    error_message = "Pod Identity Agent must be configured."
  }
}

run "reject_invalid_node_scaling" {
  command = plan

  variables {
    node_scaling = {
      min_size     = 2
      desired_size = 5
      max_size     = 4
    }
  }

  expect_failures = [
    var.node_scaling
  ]
}

run "reject_unrestricted_public_endpoint" {
  command = plan

  variables {
    endpoint_public_access = true
    public_access_cidrs    = ["0.0.0.0/0"]
  }

  expect_failures = [
    var.public_access_cidrs
  ]
}

run "reject_missing_administrator" {
  command = plan

  variables {
    admin_principal_arns = []
  }

  expect_failures = [
    aws_eks_cluster.this
  ]
}
