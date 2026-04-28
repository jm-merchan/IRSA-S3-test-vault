# ---------------------------------------------------------------------------
# KMS key – Vault auto-unseal
# ---------------------------------------------------------------------------
resource "aws_kms_key" "vault_unseal" {
  description             = "Vault auto-unseal – ${var.cluster_name}"
  deletion_window_in_days = 30
  enable_key_rotation     = true

  tags = {
    Name      = "${var.cluster_name}-vault-unseal"
    Project   = var.cluster_name
    ManagedBy = "terraform"
  }
}

resource "aws_kms_alias" "vault_unseal" {
  name          = "alias/${var.cluster_name}-vault-unseal"
  target_key_id = aws_kms_key.vault_unseal.key_id
}
