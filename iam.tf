# ------------------------------------------------------------------------------
# Split Least-Privilege IAM Roles (Zero Static Long-Lived Access Keys in State)
# - backup_writer: strictly write-only (PutObject + KMS GenerateDataKey).
#   Cannot list, download, or delete historical backups even if host is compromised.
# - backup_reader: strictly read-only disaster-recovery restore role.
# ------------------------------------------------------------------------------
locals {
  default_account_principal = ["arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"]
  writer_principals         = length(var.writer_trusted_principal_arns) > 0 ? var.writer_trusted_principal_arns : local.default_account_principal
  reader_principals         = length(var.reader_trusted_principal_arns) > 0 ? var.reader_trusted_principal_arns : local.default_account_principal
}

data "aws_iam_policy_document" "writer_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = local.writer_principals
    }
  }
}

resource "aws_iam_role" "backup_writer" {
  name               = "${var.bucket_prefix}backup-writer-role"
  assume_role_policy = data.aws_iam_policy_document.writer_assume_role.json
}

data "aws_iam_policy_document" "backup_writer_policy" {
  statement {
    sid       = "AllowEncryptedBackupPutOnly"
    effect    = "Allow"
    actions   = ["s3:PutObject"]
    resources = ["${aws_s3_bucket.backup_vault.arn}/backups/*"]

    condition {
      test     = "StringEquals"
      variable = "s3:x-amz-server-side-encryption"
      values   = ["aws:kms"]
    }
  }

  statement {
    sid    = "AllowKmsEncryptForVault"
    effect = "Allow"
    actions = [
      "kms:Encrypt",
      "kms:GenerateDataKey",
      "kms:DescribeKey",
    ]
    resources = [aws_kms_key.vault.arn]
  }
}

resource "aws_iam_role_policy" "backup_writer" {
  name   = "backup-writer-least-privilege"
  role   = aws_iam_role.backup_writer.id
  policy = data.aws_iam_policy_document.backup_writer_policy.json
}

data "aws_iam_policy_document" "reader_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]

    principals {
      type        = "AWS"
      identifiers = local.reader_principals
    }
  }
}

resource "aws_iam_role" "backup_reader" {
  name               = "${var.bucket_prefix}backup-reader-role"
  assume_role_policy = data.aws_iam_policy_document.reader_assume_role.json
}

data "aws_iam_policy_document" "backup_reader_policy" {
  statement {
    sid       = "AllowListBackupsPrefix"
    effect    = "Allow"
    actions   = ["s3:ListBucket"]
    resources = [aws_s3_bucket.backup_vault.arn]

    condition {
      test     = "StringLike"
      variable = "s3:prefix"
      values   = ["backups/*"]
    }
  }

  statement {
    sid    = "AllowReadBackupObjects"
    effect = "Allow"
    actions = [
      "s3:GetObject",
      "s3:GetObjectVersion",
    ]
    resources = ["${aws_s3_bucket.backup_vault.arn}/backups/*"]
  }

  statement {
    sid    = "AllowKmsDecryptForRestore"
    effect = "Allow"
    actions = [
      "kms:Decrypt",
      "kms:DescribeKey",
    ]
    resources = [aws_kms_key.vault.arn]
  }
}

resource "aws_iam_role_policy" "backup_reader" {
  name   = "backup-reader-least-privilege"
  role   = aws_iam_role.backup_reader.id
  policy = data.aws_iam_policy_document.backup_reader_policy.json
}
