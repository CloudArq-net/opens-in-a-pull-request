# Two roles that GitHub Actions of one repository may assume. Every name and
# number here is made up, and nothing of it is ever applied: the state beside
# this file says what "now" is, so that a plan needs no AWS account.

terraform {
  required_version = ">= 1.9"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region                      = "eu-central-1"
  skip_credentials_validation = true
  skip_metadata_api_check     = true
  skip_requesting_account_id  = true
}

locals {
  github = "token.actions.githubusercontent.com"
  # Who may assume each role: the subject GitHub writes into a run's token.
  subjects = {
    deploy  = "repo:acme/app:environment:prod"
    preview = "repo:acme/app:ref:refs/heads/main"
  }
}

resource "aws_iam_role" "this" {
  for_each = local.subjects
  name     = each.key

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Action    = "sts:AssumeRoleWithWebIdentity"
      Principal = { Federated = "arn:aws:iam::111122223333:oidc-provider/${local.github}" }
      Condition = {
        StringEquals = { "${local.github}:aud" = "sts.amazonaws.com" }
        StringLike   = { "${local.github}:sub" = each.value }
      }
    }]
  })
}
