output "website_url" {
  description = "The URL where your resume is accessible"
  value       = var.domain_name != null ? "https://${var.domain_name}" : "https://${module.frontend.cloudfront_domain_name}"
}

output "api_gateway_url" {
  description = "Visitor counter API endpoint — paste this into counter.js"
  value       = module.backend.api_gateway_url
}

output "s3_bucket_name" {
  description = "S3 bucket name — used by the CI/CD pipeline to sync frontend files"
  value       = module.frontend.s3_bucket_name
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID — used by CI/CD to invalidate the cache after a deploy"
  value       = module.frontend.cloudfront_distribution_id
}
