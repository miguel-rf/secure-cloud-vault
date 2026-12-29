output "vault_bucket_name" {
  description = "Name of the hardened S3 backup vault bucket."
  value       = aws_s3_bucket.backup_vault.id
}

output "vault_bucket_arn" {
  description = "ARN of the hardened S3 backup vault bucket."
  value       = aws_s3_bucket.backup_vault.arn
}

output "access_logs_bucket_name" {
  description = "Name of the dedicated S3 server access logs bucket."
  value       = aws_s3_bucket.access_logs.id
}

output "kms_key_arn" {
  description = "ARN of the customer-managed KMS key encrypting vault backups."
  value       = aws_kms_key.vault.arn
}

output "backup_writer_role_arn" {
  description = "Write-only IAM role ARN for scheduled backup uploads (no read/delete rights)."
  value       = aws_iam_role.backup_writer.arn
}

output "backup_reader_role_arn" {
  description = "Read-only IAM role ARN for authorized disaster-recovery restores."
  value       = aws_iam_role.backup_reader.arn
}
