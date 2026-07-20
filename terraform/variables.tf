variable "aws_region" {
  description = "AWS region to deploy resources in"
  type        = string
  default     = "us-east-1" # required to match the ACM/CloudFront alias region
}

variable "environment" {
  description = "Deployment environment prefix applied to resource names (e.g. prod, dev)"
  type        = string
  default     = "prod"
}

variable "bucket_name" {
  description = "Name of the S3 bucket for the static resume website (must be globally unique)"
  type        = string
}

variable "domain_name" {
  description = "Custom domain for the resume (e.g. resume.yourdomain.com). Leave as null to use the CloudFront domain instead."
  type        = string
  default     = null
}

variable "hosted_zone_name" {
  description = "Route 53 hosted zone name (e.g. yourdomain.com). Required only when domain_name is set."
  type        = string
  default     = null
}

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table that stores the visitor count"
  type        = string
  default     = "resume-visitor-count"
}
