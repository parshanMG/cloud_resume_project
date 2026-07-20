terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }

  # Remote state so both your laptop and GitHub Actions read/write the same
  # state file. Bucket + lock table are created once via terraform/bootstrap.
  # Values here are placeholders — override them with -backend-config
  # (see terraform/backend.hcl.example) since backend blocks can't use variables.
  backend "s3" {
    bucket         = "REPLACE_WITH_YOUR_STATE_BUCKET_NAME"
    key            = "cloud-resume/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "terraform-state-lock"
    encrypt        = true
  }
}

# Default provider — used for all resources except ACM
provider "aws" {
  region = var.aws_region
}

# ACM certificates for CloudFront must live in us-east-1 regardless of your main region
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}

# ── Frontend (S3 + CloudFront + Route53 + ACM) ────────────────────────────────
module "frontend" {
  source           = "./modules/frontend"
  bucket_name      = var.bucket_name
  domain_name      = var.domain_name
  hosted_zone_name = var.hosted_zone_name

  # Pass both providers so the module can create the ACM cert in us-east-1
  providers = {
    aws           = aws
    aws.us_east_1 = aws.us_east_1
  }
}

# ── Backend (DynamoDB + Lambda + API Gateway) ─────────────────────────────────
module "backend" {
  source              = "./modules/backend"
  environment         = var.environment
  dynamodb_table_name = var.dynamodb_table_name

  # Path to lambda_function.py relative to this root module
  lambda_source_path = "${path.module}/../backend/lambda_function.py"

  # CORS allowed origin: custom domain if set, otherwise the CloudFront domain
  allowed_origin = var.domain_name != null ? "https://${var.domain_name}" : "https://${module.frontend.cloudfront_domain_name}"
}
