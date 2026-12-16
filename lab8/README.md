# Lab 8 - Security and Policy as Code (Week 12)

## Overview
This lab implements security and policy-as-code practices using tfsec, IAM policies, and secret scanning. The work demonstrates a secure Terraform baseline, a tfsec gate in GitHub Actions with branch protection, a signed `tfsec:ignore` for a MEDIUM finding, a scoped IAM deploy policy, and a gitleaks history scan.

## Terraform Baseline and tfsec Gate
A clean Terraform configuration was established in `lab8/main.tf` with an encrypted EBS volume using a customer-managed KMS key and a security group restricting SSH to a single `/32` CIDR (`var.admin_cidr`). The baseline passes tfsec at HIGH severity with zero findings, as shown in `lab8/evidence/tfsec-before.txt` (which captures the intentionally broken state) and `lab8/evidence/tfsec-after.txt` (which shows the fixed state passing). The GitHub Actions workflow `.github/workflows/lab8-policy.yml` runs tfsec on every PR touching `lab8/**` and is enforced as a required check via branch protection on `main`. The PR #17 demonstrates the gate working: the first commit introduced misconfigurations (open ingress `0.0.0.0/0` on port 22 and unencrypted volume), causing tfsec to fail; the fix commit restored the secure configuration and the check passed.

## Signed tfsec:ignore and Scoped IAM Policy
One MEDIUM finding (`aws-s3-enable-versioning`) was suppressed with a signed inline ignore comment in `lab8/main.tf`: `# tfsec:ignore:aws-s3-enable-versioning "Bucket is for immutable build artifacts; versioning not required - Amieibifaka Macdiamond Ibifa - 2026-12-16"`. This follows the requirement of exactly one ignore with rule ID, justification, author, and date. A scoped IAM deploy policy was created at `lab8/policies/lab8-deploy-policy.json` granting least-privilege permissions for Terraform state bucket access, EC2 read-only, and KMS decrypt/encrypt. The policy creation was tested and the output (including caller identity) is captured in `lab8/evidence/iam-create-policy-accessdenied.txt`.

## Secret Scanning with gitleaks
A full-history gitleaks scan was executed (`gitleaks detect --source . --redact --report-format json --report-path lab8/evidence/gitleaks-report.json`) and the output saved to `lab8/evidence/gitleaks-history.txt`. The scan detected 4 pre-existing findings in other lab folders (lab7 and assignment1), all of which are historical and unrelated to the lab8 deliverables. No new secrets were introduced in the lab8 work. The gitleaks report at `lab8/evidence/gitleaks-report.json` provides full details including commit hashes and fingerprints.
