output "cluster_name" {
  description = "EKS cluster name."
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS API server endpoint."
  value       = module.eks.cluster_endpoint
}

output "cluster_certificate_authority_data" {
  description = "Base64-encoded certificate authority data for the cluster."
  value       = module.eks.cluster_certificate_authority_data
  sensitive   = true
}

output "cluster_oidc_issuer_url" {
  description = "OIDC issuer URL used to create IRSA roles."
  value       = module.eks.cluster_oidc_issuer_url
}

output "oidc_provider_arn" {
  description = "ARN of the OIDC provider (used when creating IRSA roles for Vault)."
  value       = module.eks.oidc_provider_arn
}

output "vpc_id" {
  description = "VPC ID."
  value       = module.vpc.vpc_id
}

output "private_subnet_ids" {
  description = "IDs of the private subnets."
  value       = module.vpc.private_subnets
}

output "public_subnet_ids" {
  description = "IDs of the public subnets (used by the Vault load balancer)."
  value       = module.vpc.public_subnets
}

output "configure_kubectl" {
  description = "Command to update your local kubeconfig."
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name}"
}

output "eks_connect_command" {
  description = "Command to connect kubectl to the EKS cluster and verify access."
  value       = "aws eks update-kubeconfig --region ${var.aws_region} --name ${module.eks.cluster_name} && kubectl get nodes"
}

# ---------------------------------------------------------------------------
# Vault-related outputs
# ---------------------------------------------------------------------------
output "vault_kms_key_arn" {
  description = "ARN of the KMS key used for Vault auto-unseal."
  value       = aws_kms_key.vault_unseal.arn
}

output "vault_kms_key_id" {
  description = "ID of the KMS key used for Vault auto-unseal."
  value       = aws_kms_key.vault_unseal.key_id
}

output "vault_irsa_role_arn" {
  description = "ARN of the IRSA IAM role attached to the Vault service account."
  value       = module.vault_irsa_role.iam_role_arn
}

output "vault_snapshots_bucket" {
  description = "Name of the S3 bucket used for Vault snapshots."
  value       = aws_s3_bucket.vault_snapshots.id
}

output "vault_load_balancer_hostname" {
  description = "AWS DNS name of the public NLB fronting the Vault cluster."
  value       = data.kubernetes_service_v1.vault.status[0].load_balancer[0].ingress[0].hostname
}

output "vault_addr" {
  description = "Public Vault API address using the Route 53 CNAME record."
  value       = "http://${aws_route53_record.vault.fqdn}:8200"
}

output "vault_init_command" {
  description = "Command to export VAULT_ADDR and initialize Vault. Store the generated unseal/recovery keys and root token securely."
  value       = "export VAULT_ADDR=http://${aws_route53_record.vault.fqdn}:8200 && vault operator init"
}

output "vault_fqdn" {
  description = "Public FQDN mapped to the Vault load balancer hostname."
  value       = aws_route53_record.vault.fqdn
}

output "automated_snapshot_config" {
  description = "Rendered Vault Enterprise automated snapshot config file."
  value       = local_file.aws_snapshot_config.filename
}

output "automated_snapshot_write_command" {
  description = "Vault API command to configure automated snapshots after Vault is initialized, unsealed, and VAULT_TOKEN is set."
  value       = "vault write sys/storage/raft/snapshot-auto/config/s3 @${local_file.aws_snapshot_config.filename}"
}
