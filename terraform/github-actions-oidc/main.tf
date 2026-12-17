terraform {
  required_version = ">= 1.17.3"

  backend "s3" {
    bucket       = "petersouter.xyz-terraform-state"
    key          = "github-actions-oidc/terraform.tfstate"
    region       = "eu-west-1"
    encrypt      = true
    use_lockfile = true
  }
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
  }
}

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "terraform"
    }
  }
}

# GitHub OIDC Provider for GitHub Actions
resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = [
    "sts.amazonaws.com",
  ]

  # Note: thumbprint_list is not required when using AWS provider v5.81.0+
  # AWS now validates OIDC providers via root CAs automatically
  # Current provider version: 5.100.0

  tags = {
    Name = "github-actions-oidc"
  }
}

# IAM Role for GitHub Actions
resource "aws_iam_role" "github_actions" {
  name = "${var.project_name}-github-actions-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }
        Action = "sts:AssumeRoleWithWebIdentity"
        Condition = {
          # Only master can assume this role: PRs, other branches and manual
          # runs on other branches are refused. Uses GitHub's default subject
          # format; a job that sets `environment:` gets a different subject.
          StringEquals = {
            "token.actions.githubusercontent.com:aud" : "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" : "repo:${var.github_repository}:ref:refs/heads/master"
          }
        }
      }
    ]
  })

  description = "IAM role for GitHub Actions to deploy to S3"

  tags = {
    Name = "${var.project_name}-github-actions-role"
  }
}

# IAM Policy for S3 website deployment
resource "aws_iam_role_policy" "s3_deployment" {
  name = "${var.project_name}-s3-deployment-policy"
  role = aws_iam_role.github_actions.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:ListBucket",
          "s3:GetBucketLocation"
        ]
        Resource = [
          "arn:aws:s3:::${var.s3_bucket_name}"
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "s3:PutObject",
          "s3:PutObjectAcl",
          "s3:GetObject"
          # No s3:DeleteObject: deploys never delete (maxDeletes: 0), because
          # the bucket still serves legacy URLs and images
        ]
        Resource = [
          "arn:aws:s3:::${var.s3_bucket_name}/*"
        ]
      }
    ]
  })
}

# CloudFront invalidation policy (optional, for CDN)
resource "aws_iam_role_policy" "cloudfront_invalidation" {
  count = var.enable_cloudfront_invalidation ? 1 : 0
  name  = "${var.project_name}-cloudfront-invalidation-policy"
  role  = aws_iam_role.github_actions.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "cloudfront:CreateInvalidation",
          "cloudfront:GetInvalidation",
          "cloudfront:ListInvalidations"
        ]
        Resource = [
          "arn:aws:cloudfront::*:distribution/${var.cloudfront_distribution_id}"
        ]
      }
    ]
  })
}

# Outputs
output "github_actions_role_arn" {
  description = "ARN of the IAM role for GitHub Actions"
  value       = aws_iam_role.github_actions.arn
}

output "github_actions_role_name" {
  description = "Name of the IAM role for GitHub Actions"
  value       = aws_iam_role.github_actions.name
}
