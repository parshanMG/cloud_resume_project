output "cloudfront_domain_name" {
  description = "Auto-assigned CloudFront domain (e.g. d1234abcd.cloudfront.net) — use this to test before buying a domain"
  value       = aws_cloudfront_distribution.resume_distribution.domain_name
}

output "s3_bucket_name" {
  description = "S3 bucket name"
  value       = aws_s3_bucket.resume_bucket.id
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID"
  value       = aws_cloudfront_distribution.resume_distribution.id
}
