# Terraform AWS Infrastructure — Complete Implementation Guide

**Project:** Modular Terraform configurations for AWS (VPC, EC2, RDS, S3)  
**Features:** S3 remote state · DynamoDB state locking · 3 parallel environments (dev / staging / prod) · Zero manual provisioning

---

## Repository Structure

```
terraform-aws-infra/
├── .github/
│   └── workflows/
│       └── terraform.yml          # CI/CD — all 3 envs run in parallel
├── scripts/
│   └── bootstrap.sh               # One-time: creates S3 bucket + DynamoDB table
├── modules/
│   ├── vpc/                       # VPC, subnets, IGW, NAT, route tables
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── ec2/                       # Launch template, ASG, security group
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   ├── rds/                       # PostgreSQL RDS, subnet group, SG
│   │   ├── main.tf
│   │   ├── variables.tf
│   │   └── outputs.tf
│   └── s3/                        # App assets bucket, versioning, encryption
│       ├── main.tf
│       ├── variables.tf
│       └── outputs.tf
├── environments/
│   ├── dev/
│   │   ├── main.tf                # Wires all modules; backend key = "dev/..."
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── terraform.tfvars       # VPC 10.10.0.0/16, t3.micro, db.t3.micro
│   ├── staging/
│   │   ├── main.tf                # backend key = "staging/..."
│   │   ├── variables.tf
│   │   ├── outputs.tf
│   │   └── terraform.tfvars       # VPC 10.20.0.0/16, t3.small, db.t3.small
│   └── prod/
│       ├── main.tf                # backend key = "prod/...", multi_az=true
│       ├── variables.tf
│       ├── outputs.tf
│       └── terraform.tfvars       # VPC 10.30.0.0/16, t3.medium, db.t3.medium
└── backend.tf                     # Global S3 backend reference (docs only)
```

---

## Prerequisites

| Tool | Version | Install |
|------|---------|---------|
| Terraform | ≥ 1.6.0 | https://developer.hashicorp.com/terraform/install |
| AWS CLI | ≥ 2.x | https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html |
| Git | any | https://git-scm.com |

AWS IAM user/role needs these policies:
- `AmazonVPCFullAccess`
- `AmazonEC2FullAccess`
- `AmazonRDSFullAccess`
- `AmazonS3FullAccess`
- `AmazonDynamoDBFullAccess`

---

## Step 1 — Clone / Initialize the Repo

```bash
git clone https://github.com/YOUR_USERNAME/terraform-aws-infra.git
cd terraform-aws-infra
```

Configure AWS credentials:
```bash
aws configure
# AWS Access Key ID:     <your key>
# AWS Secret Access Key: <your secret>
# Default region:        us-east-1
# Output format:         json
```

---

## Step 2 — Bootstrap Remote State (Run Once)

This creates the S3 bucket and DynamoDB table that store Terraform state for ALL environments.

```bash
chmod +x scripts/bootstrap.sh
./scripts/bootstrap.sh
```

What it creates:
- **S3 Bucket** `tf-state-infra-project` — versioned, encrypted, public access blocked
- **DynamoDB Table** `terraform-state-lock` — `LockID` (String) partition key, PAY_PER_REQUEST billing

> **Why?** Without remote state, multiple engineers running `terraform apply` simultaneously would corrupt the state file. DynamoDB locking ensures only one `apply` runs at a time per environment.

---

## Step 3 — Understand the Module Architecture

### VPC Module (`modules/vpc/`)
Creates a production-grade network:
- 1 VPC per environment (non-overlapping CIDRs: 10.10/16, 10.20/16, 10.30/16)
- 2 public subnets (across 2 AZs) → Internet Gateway
- 2 private subnets (across 2 AZs) → NAT Gateway
- Separate route tables for public and private tiers

### EC2 Module (`modules/ec2/`)
Creates a horizontally scalable compute tier:
- `aws_launch_template` with Amazon Linux 2023, GP3 encrypted EBS, SSM Agent pre-installed
- `aws_autoscaling_group` in private subnets (instances never have public IPs)
- Security group: SSH from private CIDRs only; HTTP/HTTPS from anywhere

### RDS Module (`modules/rds/`)
Creates a managed PostgreSQL database:
- Private subnets only; security group only allows access from EC2 security group
- Storage encrypted, automated backups
- `multi_az = true` and `deletion_protection = true` in **prod only**
- No final snapshot in dev/staging (saves cost); final snapshot in prod

### S3 Module (`modules/s3/`)
Creates an application assets bucket:
- Versioning enabled
- AES-256 server-side encryption
- All public access blocked
- Lifecycle rule: delete old non-current versions after 90 days
- Bucket name includes `account_id` to guarantee global uniqueness

---

## Step 4 — Deploy the Dev Environment

```bash
cd environments/dev

# Initialize (downloads providers, configures S3 backend)
terraform init

# Preview what will be created
TF_VAR_db_password="YourSecurePass123!" terraform plan

# Apply — zero manual provisioning
TF_VAR_db_password="YourSecurePass123!" terraform apply
```

Confirm with `yes`. Terraform creates ~25 resources in ~5 minutes.

View outputs:
```bash
terraform output
# vpc_id         = "vpc-0abc1234..."
# db_endpoint    = "dev-db.xxxx.us-east-1.rds.amazonaws.com:5432"
# s3_bucket      = "dev-app-assets-123456789012"
# asg_name       = "dev-asg"
```

---

## Step 5 — Deploy Staging and Prod in Parallel

Each environment has its own state file under a different S3 key (`staging/terraform.tfstate`, `prod/terraform.tfstate`) — they are completely isolated.

Open **3 terminal windows** and run concurrently:

**Terminal 1 (already done above):**
```bash
cd environments/dev && terraform apply   # Already complete
```

**Terminal 2:**
```bash
cd environments/staging
terraform init
TF_VAR_db_password="StagingPass456!" terraform apply
```

**Terminal 3:**
```bash
cd environments/prod
terraform init
TF_VAR_db_password="ProdPass789!" terraform apply
```

All three run in parallel — there is no cross-environment dependency.

### Environment Differences at a Glance

| Setting | dev | staging | prod |
|---------|-----|---------|------|
| VPC CIDR | 10.10.0.0/16 | 10.20.0.0/16 | 10.30.0.0/16 |
| EC2 type | t3.micro | t3.small | t3.medium |
| ASG desired | 1 | 2 | 3 |
| RDS type | db.t3.micro | db.t3.small | db.t3.medium |
| Multi-AZ RDS | false | false | **true** |
| Deletion protection | false | false | **true** |
| State S3 key | dev/terraform.tfstate | staging/terraform.tfstate | prod/terraform.tfstate |

---

## Step 6 — State Locking in Action

Try running `terraform apply` in the same environment from two terminals simultaneously. The second one will immediately print:

```
Error: Error acquiring the state lock
  Lock Info:
    ID:        f1a2b3c4-...
    Path:      tf-state-infra-project/dev/terraform.tfstate
    Operation: OperationTypeApply
    Who:       user@hostname
    Created:   2024-01-15 10:23:45 UTC
```

The DynamoDB table has an item with `LockID = tf-state-infra-project/dev/terraform.tfstate` for the duration of the apply. It is automatically deleted on completion.

---

## Step 7 — CI/CD with GitHub Actions

The workflow (`.github/workflows/terraform.yml`) uses a **matrix strategy** to run all 3 environments in parallel on every push to `main`.

### Setup required in GitHub:

1. **OIDC trust** — create an IAM role in each AWS account with a trust policy for GitHub Actions:
```json
{
  "Effect": "Allow",
  "Principal": { "Federated": "arn:aws:iam::ACCOUNT_ID:oidc-provider/token.actions.githubusercontent.com" },
  "Action": "sts:AssumeRoleWithWebIdentity",
  "Condition": {
    "StringEquals": { "token.actions.githubusercontent.com:aud": "sts.amazonaws.com" },
    "StringLike":   { "token.actions.githubusercontent.com:sub": "repo:YOUR_ORG/terraform-aws-infra:*" }
  }
}
```

2. **GitHub Secrets** (Settings → Secrets → Actions):

| Secret | Value |
|--------|-------|
| `AWS_ROLE_ARN_DEV` | `arn:aws:iam::111111111111:role/github-actions-dev` |
| `AWS_ROLE_ARN_STAGING` | `arn:aws:iam::222222222222:role/github-actions-staging` |
| `AWS_ROLE_ARN_PROD` | `arn:aws:iam::333333333333:role/github-actions-prod` |
| `DB_PASSWORD_DEV` | your dev DB password |
| `DB_PASSWORD_STAGING` | your staging DB password |
| `DB_PASSWORD_PROD` | your prod DB password |

3. Push to `main` — watch all 3 jobs run in parallel in the Actions tab.

---

## Step 8 — Making Changes

To update infrastructure (e.g. scale up dev EC2):

```bash
# Edit environments/dev/terraform.tfvars
ec2_instance_type = "t3.small"   # was t3.micro

# Plan, review, apply
cd environments/dev
terraform plan
terraform apply
```

Terraform will show exactly what changes (`~ update in-place` vs `+/- replace`). It only touches the dev environment — staging and prod are unaffected.

---

## Step 9 — Tear Down (When Done)

```bash
# Destroy in reverse order of sensitivity
cd environments/dev   && terraform destroy
cd environments/staging && terraform destroy
# Prod: deletion_protection=true on RDS must be disabled first
cd environments/prod
# Edit main.tf: deletion_protection = false
terraform apply       # removes protection
terraform destroy     # now works
```

Remove bootstrap resources manually:
```bash
aws s3 rb s3://tf-state-infra-project --force
aws dynamodb delete-table --table-name terraform-state-lock --region us-east-1
```

---

## Security Best Practices Applied

- **No secrets in code** — `db_password` passed via `TF_VAR_db_password` env var or GitHub Secrets
- **Encrypted state** — S3 bucket uses AES-256, `encrypt = true` in backend config
- **Encrypted RDS** — `storage_encrypted = true`
- **Encrypted EBS** — `encrypted = true` in launch template
- **Private EC2 instances** — ASG deploys to private subnets only
- **Private RDS** — `publicly_accessible = false`; access gated by security group
- **S3 public access blocked** — all four `block_public_*` settings enabled
- **OIDC for CI/CD** — no long-lived AWS keys stored in GitHub

---

## Troubleshooting

**`Error: Failed to get existing workspaces: S3 bucket not found`**  
→ Run `./scripts/bootstrap.sh` first, then `terraform init`.

**`Error: Error acquiring the state lock`**  
→ Another apply is running. If stale: `terraform force-unlock <LOCK_ID>`.

**`InvalidClientTokenId` on apply**  
→ AWS credentials expired. Re-run `aws configure` or refresh your assumed role.

**RDS destroy fails with "deletion protection enabled"**  
→ Set `deletion_protection = false` in prod `main.tf`, `terraform apply`, then `terraform destroy`.
