
# IAM Role for Vault Pods (IRSA)
module "vault_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "${var.cluster_name}-vault"

  role_policy_arns = {
    policy = aws_iam_policy.vault_kms.arn
  }

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["${var.vault_namespace}:vault"]
    }
  }

  tags = {
    Environment = "dev"
    Terraform   = "true"
  }
}

# IAM Policy for Vault KMS access
resource "aws_iam_policy" "vault_kms" {
  name        = "${var.cluster_name}-vault-kms"
  description = "Policy for Vault to use KMS for auto-unseal"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:DescribeKey",
          "kms:ReEncrypt*",
          "kms:TagResource",
          "sts:AssumeRole"
        ]
        Resource = aws_kms_key.vault.arn
      }
    ]
  })
}

# IAM Role for EBS CSI Driver
module "ebs_csi_irsa" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.0"

  role_name = "${var.cluster_name}-ebs-csi-driver"

  attach_ebs_csi_policy = true

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["kube-system:ebs-csi-controller-sa"]
    }
  }

  tags = {
    Environment = "dev"
    Terraform   = "true"
  }
}
