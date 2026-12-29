# Secure Cloud Vault (AWS IaC · Terraform)

[![CI](https://github.com/miguel-rf/secure-cloud-vault/actions/workflows/ci.yml/badge.svg)](https://github.com/miguel-rf/secure-cloud-vault/actions/workflows/ci.yml)
[![Terraform](https://img.shields.io/badge/Terraform-%3E%3D1.9-623CE4)](versions.tf)
[![IaC Security](https://img.shields.io/badge/Trivy_IaC-HIGH%2FCRITICAL_Gate-green)](.github/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-lightgrey)](LICENSE)

An **Infrastructure as Code (IaC)** blueprint in Terraform that provisions a **ransomware-resistant, immutable AWS S3 backup vault** with Customer-Managed KMS encryption, S3 Object Lock, TLS-only bucket policies, dedicated server access logging, and **split write-only / read-only IAM roles** — designed as the cloud destination for [**`miguel-rf/hardened-backup-agent`**](https://github.com/miguel-rf/hardened-backup-agent).

---

## Architecture

```mermaid
flowchart LR
    HOST["Backup Host\n(hardened-backup-agent)"] -->|AssumeRole write-only\nHTTPS + SSE-KMS| WROLE["IAM Role: backup_writer\nPutObject backups/* ONLY\nNo Get / No Delete"]
    DR["DR Operator\n(Restore Workstation)"] -->|AssumeRole read-only\nHTTPS| RROLE["IAM Role: backup_reader\nListBucket + GetObject ONLY\nNo Put / No Delete"]
    WROLE --> VAULT["S3 Backup Vault\nObject Lock GOVERNANCE/COMPLIANCE\nVersioning + Public Access Block\nDeny HTTP + Deny non-KMS"]
    RROLE --> VAULT
    KMS["AWS KMS CMK\nAuto-Rotation Enabled\n30-day Deletion Window"] -.->|Encrypt / Decrypt| VAULT
    VAULT -->|Server Access Logs| LOGS["Dedicated S3 Access Logs Bucket\nSSE-S3 + TLS-only + 90d Lifecycle"]
```

---

## Defense-in-Depth Security Controls

| Threat Scenario | Terraform Control Implemented |
| :--- | :--- |
| **Ransomware deleting or overwriting backups** | **S3 Object Lock** (`GOVERNANCE` or `COMPLIANCE` WORM retention) + **S3 Versioning** + `force_destroy = false` by default + **write-only `backup_writer` role** (zero `GetObject`/`DeleteObject` rights). |
| **Leaked static IAM credentials in Terraform state** | **Zero static `aws_iam_access_key` resources.** Uses short-lived STS credentials via split least-privilege IAM Roles (`backup_writer` and `backup_reader`). |
| **Public bucket exposure / ACL misconfiguration** | All four **S3 Public Access Block** flags enabled + **`BucketOwnerEnforced`** ownership controls disabling legacy ACLs. |
| **Cleartext transit or unencrypted uploads** | Bucket policy explicitly **denies `aws:SecureTransport = false`** (TLS-only) and **denies `s3:PutObject` without `aws:kms`**. |
| **Weak encryption / unmanaged keys** | Dedicated **Customer-Managed KMS Key (CMK)** with automatic annual key rotation, 30-day deletion window, S3 Bucket Keys enabled, and split KMS policy (`Encrypt`/`GenerateDataKey` for writer, `Decrypt` for reader). |
| **Lack of forensic visibility & storage bloat** | Dedicated encrypted **S3 Server Access Logs** bucket (SSE-S3 per AWS log delivery requirement) + lifecycle rules aborting stale multipart uploads after 7 days and transitioning noncurrent versions to Glacier Instant Retrieval. |
| **IaC regressions** | SHA-pinned GitHub Actions CI running `terraform fmt -check`, `terraform validate`, and **Trivy IaC (`HIGH`/`CRITICAL` fail-closed gate)** on every push and PR. |

---

## Quick Start

### 1. Clone and Configure

```bash
git clone https://github.com/miguel-rf/secure-cloud-vault.git
cd secure-cloud-vault
cp terraform.tfvars.example terraform.tfvars
```

Edit `terraform.tfvars` to restrict `writer_trusted_principal_arns` and `reader_trusted_principal_arns` to your workload / operator IAM ARNs.

### 2. Validate and Deploy

```bash
terraform init
terraform fmt -check
terraform validate
terraform plan
terraform apply
```

### 3. Connect `hardened-backup-agent`

Use the Terraform outputs (`vault_bucket_name`, `kms_key_arn`, `backup_writer_role_arn`, `backup_reader_role_arn`) with [**`miguel-rf/hardened-backup-agent`**](https://github.com/miguel-rf/hardened-backup-agent) via AWS STS temporary credentials (`aws sts assume-role` / instance profile / OIDC).
