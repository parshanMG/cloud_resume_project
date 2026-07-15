# Backend module variables

variable "dynamodb_table_name" {
  description = "Name of the DynamoDB table to store the visitor count"
  type        = string
  default     = "resume-visitor-count"
}

variable "environment" {
  description = "Deployment environment prefix (e.g. prod, dev)"
  type        = string
  default     = "prod"
}

variable "lambda_source_path" {
  description = "Absolute path to lambda_function.py"
  type        = string
}

variable "allowed_origin" {
  description = "The CloudFront or custom domain allowed to call the API (used for CORS). E.g. https://yourdomain.com"
  type        = string
}
