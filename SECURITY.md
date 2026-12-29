# Security Policy — Secure Cloud Vault

## Reporting a Vulnerability

Please **do not** open public GitHub issues with exploit details.

* **Primary channel:** [GitHub Private Vulnerability Reporting](https://github.com/miguel-rf/secure-cloud-vault/security/advisories/new) (Security tab → *Report a vulnerability*).
* **State security notice:** never commit `*.tfstate` or `terraform.tfvars` files. Store production Terraform state in an encrypted remote backend with state locking.
