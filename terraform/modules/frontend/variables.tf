# Frontend module variables
variable "bucket_name" {
  description = "The name of the S3 bucket to create"
  type        = string
}

variable "domain_name" {
  description = "The custom domain name for the resume (e.g. resume.yourdomain.com)"
  type        = string
}

variable "hosted_zone_name" {
  description = "The Route 53 hosted zone name (e.g. yourdomain.com) — must already exist"
  type        = string
}