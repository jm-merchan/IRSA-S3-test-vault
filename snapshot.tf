# ---------------------------------------------------------------------------
# Render Vault Enterprise automated snapshot configuration
# ---------------------------------------------------------------------------
resource "local_file" "aws_snapshot_config" {
  filename = "${path.module}/manifest/aws-snapshot.json"

  content = templatefile("${path.module}/manifest/aws-snapshot.json.tpl", {
    aws_region             = var.aws_region
    vault_snapshots_bucket = aws_s3_bucket.vault_snapshots.id
  })
}