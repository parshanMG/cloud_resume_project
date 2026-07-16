# Frontend module variables
variable "bucket_name" {
  description = "The name of the S3 bucket to create"
  type        = string
}

variable "domain_name" {
  description = "Custom domain name (e.g. resume.yourdomain.com). Leave as null to use the auto-assigned CloudFront domain."
  type        = string
  default     = null
}

variable "hosted_zone_name" {
  description = "Route 53 hosted zone name (e.g. yourdomain.com). Required only when domain_name is set."
  type        = string
  default     = null
}