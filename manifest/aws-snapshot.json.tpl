{
  "storage_type": "aws-s3",
  "file_prefix": "vault",
  "interval": "1h",
  "retain": 24,
  "local_max_space": 2621440000,
  "path_prefix": "vault-snapshots",
  "aws_s3_bucket": "${vault_snapshots_bucket}",
  "aws_s3_region": "${aws_region}",
  "aws_s3_server_side_encryption": "true"
}
