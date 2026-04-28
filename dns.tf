# ---------------------------------------------------------------------------
# Public DNS for Vault
# ---------------------------------------------------------------------------
locals {
  vault_route53_zone_name = trimsuffix(var.route53_zone_name, ".")
  vault_fqdn              = var.vault_fqdn != "" ? trimsuffix(var.vault_fqdn, ".") : "vault.${local.vault_route53_zone_name}"

  # Kubernetes/AWS load balancer names must be <= 32 chars.
  vault_load_balancer_name = substr(replace("${var.cluster_name}-vault", "_", "-"), 0, 32)
}

data "aws_route53_zone" "vault" {
  count = var.route53_zone_id == "" ? 1 : 0

  name         = "${local.vault_route53_zone_name}."
  private_zone = false
}

# The NLB is created by the Kubernetes Service in the Vault Helm release.
data "kubernetes_service_v1" "vault" {
  metadata {
    name      = "vault"
    namespace = kubernetes_namespace.vault.metadata[0].name
  }

  depends_on = [helm_release.vault]
}

resource "aws_route53_record" "vault" {
  zone_id = var.route53_zone_id != "" ? var.route53_zone_id : data.aws_route53_zone.vault[0].zone_id
  name    = local.vault_fqdn
  type    = "CNAME"
  ttl     = 60
  records = [data.kubernetes_service_v1.vault.status[0].load_balancer[0].ingress[0].hostname]
}
