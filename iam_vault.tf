# ---------------------------------------------------------------------------
# IRSA role for Vault
# The role is assumed by the "vault" service account in the "vault" namespace.
# ---------------------------------------------------------------------------
module "vault_irsa_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role-for-service-accounts-eks"
  version = "~> 5.39"

  role_name = "${var.cluster_name}-vault"

  oidc_providers = {
    main = {
      provider_arn               = module.eks.oidc_provider_arn
      namespace_service_accounts = ["vault:vault"]
    }
  }

  tags = {
    Project   = var.cluster_name
    ManagedBy = "terraform"
  }
}

# ---------------------------------------------------------------------------
# KMS policy – required for auto-unseal
# IRSA works correctly here: the Vault server process calls
# AssumeRoleWithWebIdentity via the projected service-account token and then
# uses the resulting temporary credentials to call KMS Decrypt/Encrypt.
# ---------------------------------------------------------------------------
resource "aws_iam_role_policy" "vault_kms_unseal" {
  name = "${var.cluster_name}-vault-kms-unseal"
  role = module.vault_irsa_role.iam_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "VaultKMSUnseal"
        Effect = "Allow"
        Action = [
          "kms:Decrypt",
          "kms:Encrypt",
          "kms:DescribeKey",
          "kms:GenerateDataKey",
        ]
        Resource = aws_kms_key.vault_unseal.arn
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# S3 policy – intended for Vault automated raft snapshots
#
# EXPECTED IRSA LIMITATION (this is the intentional demonstration):
#
# Vault Enterprise automated snapshots are configured through the Vault API:
#   sys/storage/raft/snapshot-auto/config/<name>
#
# The Vault IRSA role has S3 access, but automated snapshots do not use IRSA
# web-identity credentials for the S3 destination. The snapshot write therefore
# fails even though this role has the bucket policy below.
#
# Use manifest/aws-snapshot.json.tpl as the payload template after Vault is
# initialized and unsealed, then inspect the snapshot-auto status/error output.
# ---------------------------------------------------------------------------
resource "aws_iam_role_policy" "vault_s3_snapshots" {
  name = "${var.cluster_name}-vault-s3-snapshots"
  role = module.vault_irsa_role.iam_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "VaultSnapshotS3"
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:ListBucket",
          "s3:DeleteObject",
          "s3:GetBucketLocation",
        ]
        Resource = [
          aws_s3_bucket.vault_snapshots.arn,
          "${aws_s3_bucket.vault_snapshots.arn}/*",
        ]
      }
    ]
  })
}
