#!/bin/bash
# bootstrap.sh — Run ONCE before terraform init
# Creates S3 remote state bucket and DynamoDB lock table

set -e

BUCKET_NAME="tf-state-infra-project"
DYNAMODB_TABLE="terraform-state-lock"
REGION="us-east-1"

echo "==> Creating S3 bucket for Terraform remote state..."
aws s3api create-bucket \
  --bucket "$BUCKET_NAME" \
  --region "$REGION" \
  --create-bucket-configuration LocationConstraint="$REGION" 2>/dev/null || echo "Bucket may already exist, continuing..."

aws s3api put-bucket-versioning \
  --bucket "$BUCKET_NAME" \
  --versioning-configuration Status=Enabled

aws s3api put-bucket-encryption \
  --bucket "$BUCKET_NAME" \
  --server-side-encryption-configuration '{
    "Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"}}]
  }'

aws s3api put-public-access-block \
  --bucket "$BUCKET_NAME" \
  --public-access-block-configuration \
    "BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true"

echo "==> Creating DynamoDB table for state locking..."
aws dynamodb create-table \
  --table-name "$DYNAMODB_TABLE" \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region "$REGION" 2>/dev/null || echo "Table may already exist, continuing..."

echo ""
echo "Bootstrap complete!"
echo "  S3 Bucket   : $BUCKET_NAME"
echo "  DynamoDB    : $DYNAMODB_TABLE"
echo "  Region      : $REGION"
echo ""
echo "Now run: terraform init"
