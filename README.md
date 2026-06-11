# Terraform AWS Infrastructure

Modular, multi-environment AWS infrastructure with S3 remote state, DynamoDB state locking, and zero manual provisioning — supporting **dev**, **staging**, and **prod** in parallel.

## Architecture

```
                        ┌─────────────────────────────────────┐
                        │           AWS Account                │
                        │                                      │
                        │  ┌────────┐ ┌─────────┐ ┌────────┐ │
                        │  │  dev   │ │ staging │ │  prod  │ │ ← 3 isolated VPCs
                        │  │VPC     │ │ VPC     │ │ VPC    │ │
                        │  │10.10/16│ │10.20/16 │ │10.30/16│ │
                        │  └────────┘ └─────────┘ └────────┘ │
                        │                                      │
                        │  ┌──────────────────────────────┐   │
                        │  │   S3: tf-state-infra-project  │   │
                        │  │   dev/terraform.tfstate        │   │ ← Remote state
                        │  │   staging/terraform.tfstate    │   │
                        │  │   prod/terraform.tfstate       │   │
                        │  └──────────────────────────────┘   │
                        │  ┌──────────────────────────────┐   │
                        │  │ DynamoDB: terraform-state-lock│   │ ← State locking
                        │  └──────────────────────────────┘   │
                        └─────────────────────────────────────┘
```

### Per-environment network layout

```
VPC (e.g. 10.10.0.0/16)
├── Public Subnet AZ-a  ──► Internet Gateway
├── Public Subnet AZ-b  ──► Internet Gateway
│         │
│     [NAT Gateway]
│         │
├── Private Subnet AZ-a ──► EC2 ASG (Launch Template)
├── Private Subnet AZ-b ──► EC2 ASG
│                               │
│                          [ALB → Target Group]
│
└── Private Subnet AZ-a ──► RDS PostgreSQL
    Private Subnet AZ-b ──► RDS (Multi-AZ in prod)
```

## Modules

| Module | Resources Created |
|--------|------------------|
| `vpc` | VPC, 2 public + 2 private subnets, IGW, NAT GW, route tables |
| `ec2` | Launch Template (AL2023, GP3 EBS), Auto Scaling Group, Security Group |
| `rds` | PostgreSQL 15, DB Subnet Group, Parameter Group, Security Group |
| `s3` | App assets bucket (versioned, encrypted, public-access blocked) |
| `alb` | Application Load Balancer, Target Group, HTTP→HTTPS redirect, Listener |
| `iam` | EC2 instance role (SSM+S3+CW), GitHub Actions OIDC deploy role |
| `monitoring` | CloudWatch alarms (CPU, RDS, ALB 5xx), SNS alerts, Dashboard |

## Environment Comparison

| Setting | dev | staging | prod |
|---------|-----|---------|------|
| VPC CIDR | 10.10.0.0/16 | 10.20.0.0/16 | 10.30.0.0/16 |
| EC2 type | t3.micro | t3.small | t3.medium |
| ASG (desired/max) | 1 / 2 | 2 / 4 | 3 / 6 |
| RDS type | db.t3.micro | db.t3.small | db.t3.medium |
| RDS Multi-AZ | ✗ | ✗ | ✓ |
| Deletion protection | ✗ | ✗ | ✓ |
| State S3 key | `dev/terraform.tfstate` | `staging/terraform.tfstate` | `prod/terraform.tfstate` |
| Log retention | 14 days | 14 days | 90 days |

## Quick Start

### 1. Prerequisites
```bash
terraform -version   # >= 1.6.0
aws --version        # >= 2.x
aws configure        # set up credentials
```

### 2. Bootstrap remote state (once)
```bash
chmod +x scripts/bootstrap.sh
./scripts/bootstrap.sh
```

### 3. Deploy a single environment
```bash
export TF_VAR_db_password="YourSecurePass123!"
./scripts/deploy.sh dev apply
```

### 4. Deploy all 3 environments in parallel
```bash
export TF_VAR_db_password="SharedOrPerEnvPass!"
./scripts/deploy-all-parallel.sh apply
```

### 5. Validate all modules
```bash
./scripts/validate-all.sh
```

## CI/CD (GitHub Actions)

The workflow in `.github/workflows/terraform.yml` uses a **matrix strategy** to run all 3 environments in parallel on every push to `main`.

**Required GitHub Secrets:**

| Secret | Description |
|--------|-------------|
| `AWS_ROLE_ARN_DEV` | IAM role ARN for dev (OIDC) |
| `AWS_ROLE_ARN_STAGING` | IAM role ARN for staging (OIDC) |
| `AWS_ROLE_ARN_PROD` | IAM role ARN for prod (OIDC) |
| `DB_PASSWORD_DEV` | RDS password for dev |
| `DB_PASSWORD_STAGING` | RDS password for staging |
| `DB_PASSWORD_PROD` | RDS password for prod |

## Security

- Secrets passed via `TF_VAR_db_password` env var — **never committed**
- S3 state bucket: versioned, AES-256 encrypted, all public access blocked
- RDS: encrypted storage, private subnets only, security group gated
- EC2: private subnets, no direct public IPs, SSM for shell access (no SSH keys needed)
- CI/CD: OIDC-based (no long-lived AWS keys in GitHub)

## Teardown

```bash
# Dev & staging
./scripts/deploy.sh dev destroy
./scripts/deploy.sh staging destroy

# Prod — must disable deletion protection first
# Edit environments/prod/main.tf: deletion_protection = false
./scripts/deploy.sh prod apply   # removes protection
./scripts/deploy.sh prod destroy

# Remove bootstrap resources
aws s3 rb s3://tf-state-infra-project --force
aws dynamodb delete-table --table-name terraform-state-lock --region us-east-1
```
