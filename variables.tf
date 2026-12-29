variable "aws_region" {
  description = "AWS region where the encrypted backup vault and KMS CMK are provisioned."
  type        = string
  default     = "eu-north-1"
}

variable "bucket_prefix" {
  description = "Prefix for the S3 backup vault bucket name (must be lowercase alphanumeric and hyphens)."
  type        = string
  default     = "secure-vault-"

  validation {
    condition     = can(regex("^[a-z0-9-]{3,37}$", var.bucket_prefix))
    error_message = "bucket_prefix must be 3-37 lowercase alphanumeric characters or hyphens."
  }
}

variable "allow_force_destroy" {
  description = "Lab-only escape hatch allowing Terraform to destroy a non-empty vault. Keep false in production."
  type        = bool
  default     = false
}

variable "object_lock_mode" {
  description = "S3 Object Lock retention mode: GOVERNANCE (lab/recoverable by privileged admin) or COMPLIANCE (strict WORM)."
  type        = string
  default     = "GOVERNANCE"

  validation {
    condition     = contains(["GOVERNANCE", "COMPLIANCE"], var.object_lock_mode)
    error_message = "object_lock_mode must be either GOVERNANCE or COMPLIANCE."
  }
}

variable "object_lock_retention_days" {
  description = "Minimum immutable retention window in days for every uploaded encrypted backup object."
  type        = number
  default     = 30

  validation {
    condition     = var.object_lock_retention_days >= 1 && var.object_lock_retention_days <= 3650
    error_message = "object_lock_retention_days must be between 1 and 3650 days."
  }
}

variable "noncurrent_expiration_days" {
  description = "Days before noncurrent backup object versions expire (must exceed object_lock_retention_days)."
  type        = number
  default     = 365

  validation {
    condition     = var.noncurrent_expiration_days >= 31
    error_message = "noncurrent_expiration_days must be at least 31 days."
  }
}

variable "kms_deletion_window_days" {
  description = "Waiting period (7-30 days) before a scheduled KMS CMK deletion completes."
  type        = number
  default     = 30

  validation {
    condition     = var.kms_deletion_window_days >= 7 && var.kms_deletion_window_days <= 30
    error_message = "kms_deletion_window_days must be between 7 and 30 days."
  }
}

variable "writer_trusted_principal_arns" {
  description = "IAM principal ARNs (e.g., EC2/ECS/OIDC roles) allowed to assume the write-only backup role. Defaults to current AWS account root."
  type        = list(string)
  default     = []
}

variable "reader_trusted_principal_arns" {
  description = "IAM principal ARNs allowed to assume the read-only disaster-recovery restore role. Defaults to current AWS account root."
  type        = list(string)
  default     = []
}

variable "tags" {
  description = "Additional resource tags applied to all vault resources."
  type        = map(string)
  default     = {}
}
