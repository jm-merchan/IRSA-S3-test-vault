# ---------------------------------------------------------------------------
# S3 bucket – Vault automated snapshots
# ---------------------------------------------------------------------------
resource "random_id" "vault_snapshots_suffix" {
  byte_length = 4
}

resource "aws_s3_bucket" "vault_snapshots" {
  bucket = "${var.cluster_name}-vault-snapshots-${random_id.vault_snapshots_suffix.hex}"

  tags = {
    Name      = "${var.cluster_name}-vault-snapshots"
    Project   = var.cluster_name
    ManagedBy = "terraform"
  }
}

resource "aws_s3_bucket_versioning" "vault_snapshots" {
  bucket = aws_s3_bucket.vault_snapshots.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "vault_snapshots" {
  bucket = aws_s3_bucket.vault_snapshots.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm     = "aws:kms"
      kms_master_key_id = aws_kms_key.vault_unseal.arn
    }
  }
}

resource "aws_s3_bucket_public_access_block" "vault_snapshots" {
  bucket = aws_s3_bucket.vault_snapshots.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_lifecycle_configuration" "vault_snapshots" {
  bucket = aws_s3_bucket.vault_snapshots.id

  rule {
    id     = "expire-old-snapshots"
    status = "Enabled"

    filter {}

    expiration {
      days = 30
    }

    noncurrent_version_expiration {
      noncurrent_days = 7
    }
  }
}
