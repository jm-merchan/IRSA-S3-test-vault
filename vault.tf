# ---------------------------------------------------------------------------
# Kubernetes namespace
# ---------------------------------------------------------------------------
resource "kubernetes_namespace" "vault" {
  metadata {
    name = "vault"
    labels = {
      app = "vault"
    }
  }

  depends_on = [module.eks]
}

# ---------------------------------------------------------------------------
# Vault Enterprise licence secret (optional)
# Set var.vault_enterprise_license or provide vault.hclic to enable.
# ---------------------------------------------------------------------------
resource "kubernetes_secret" "vault_enterprise_license" {
  count = local.vault_enterprise_license != "" ? 1 : 0

  metadata {
    name      = "vault-license"
    namespace = kubernetes_namespace.vault.metadata[0].name
  }

  data = {
    license = local.vault_enterprise_license
  }
}

# ---------------------------------------------------------------------------
# Helm release – Vault
# ---------------------------------------------------------------------------
resource "helm_release" "vault" {
  name             = "vault"
  namespace        = kubernetes_namespace.vault.metadata[0].name
  repository       = "https://helm.releases.hashicorp.com"
  chart            = "vault"
  version          = "0.29.1"
  create_namespace = false
  wait             = true
  timeout          = 600

  values = [
    templatefile("${path.module}/manifest/values.yaml", {
      aws_region               = var.aws_region
      vault_enterprise_enabled = local.vault_enterprise_license != ""
      vault_irsa_role_arn      = module.vault_irsa_role.iam_role_arn
      vault_kms_key_id         = aws_kms_key.vault_unseal.key_id
      vault_load_balancer_name = local.vault_load_balancer_name
      vault_public_subnet_ids  = join(",", module.vpc.public_subnets)
    })
  ]

  depends_on = [
    kubernetes_namespace.vault,
    module.eks,
    module.vault_irsa_role,
    aws_kms_key.vault_unseal,
    aws_s3_bucket.vault_snapshots,
  ]
}
