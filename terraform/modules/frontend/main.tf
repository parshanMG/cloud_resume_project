# S3 + CloudFront + Route53

terraform {
  required_providers {
    aws = {
      source                = "hashicorp/aws"
      configuration_aliases = [aws.us_east_1]
    }
  }
}

resource "aws_s3_bucket" "resume_bucket" {
  bucket = var.bucket_name
  }

resource "aws_s3_bucket_public_access_block" "static_site_bucket_public_access" {
  bucket = aws_s3_bucket.resume_bucket.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "static_site_bucket_policy" {
  bucket = var.bucket_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "PublicReadGetObject"
        Principal = "*"
        Action = [
          "s3:GetObject",
        ]
        Effect = "Allow"
        Resource = [
          "arn:aws:s3:::${var.bucket_name}/*"
        ]
      },
    ]
  })

  depends_on = [aws_s3_bucket_public_access_block.static_site_bucket_public_access]
}

resource "aws_s3_bucket_website_configuration" "static_site_bucket_website_config" {
  bucket = aws_s3_bucket.resume_bucket.id

  index_document {
    suffix = "index.html"
  }

  error_document {
    key = "error.html"
  }
}

# ── ACM Certificate — only created when domain_name is provided ─────────────
# NOTE: the root main.tf must declare an aws.us_east_1 provider alias and pass it
# to this module via: providers = { aws.us_east_1 = aws.us_east_1 }
resource "aws_acm_certificate" "cert" {
  count             = var.domain_name != null ? 1 : 0
  provider          = aws.us_east_1
  domain_name       = var.domain_name
  validation_method = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "cert_validation" {
  # resolves to an empty map when no domain is set, so nothing is created
  for_each = var.domain_name != null ? {
    for dvo in aws_acm_certificate.cert[0].domain_validation_options : dvo.domain_name => {
      name   = dvo.resource_record_name
      record = dvo.resource_record_value
      type   = dvo.resource_record_type
    }
  } : {}

  allow_overwrite = true
  name            = each.value.name
  records         = [each.value.record]
  ttl             = 60
  type            = each.value.type
  zone_id         = data.aws_route53_zone.hosted_zone[0].zone_id
}

resource "aws_acm_certificate_validation" "cert_validation" {
  count                   = var.domain_name != null ? 1 : 0
  provider                = aws.us_east_1
  certificate_arn         = aws_acm_certificate.cert[0].arn
  validation_record_fqdns = [for record in aws_route53_record.cert_validation : record.fqdn]
}

# ── CloudFront Distribution ────────────────────────────────────────────────────
# Uses the S3 website endpoint as a custom HTTP origin (website endpoints are HTTP-only)
resource "aws_cloudfront_distribution" "resume_distribution" {
  origin {
    # Website endpoint, not the REST endpoint — required for index.html routing to work
    domain_name = aws_s3_bucket_website_configuration.static_site_bucket_website_config.website_endpoint
    origin_id   = "S3-${var.bucket_name}"

    custom_origin_config {
      http_port              = 80
      https_port             = 443
      origin_protocol_policy = "http-only" # S3 website endpoints only speak HTTP
      origin_ssl_protocols   = ["TLSv1.2"]
    }
  }

  enabled             = true
  is_ipv6_enabled     = true
  default_root_object = "index.html"
  # empty list = no custom domain, CloudFront assigns its own *.cloudfront.net URL
  aliases             = var.domain_name != null ? [var.domain_name] : []

  default_cache_behavior {
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    target_origin_id       = "S3-${var.bucket_name}"
    viewer_protocol_policy = "https-only"

    forwarded_values {
      query_string = false
      cookies {
        forward = "none"
      }
    }

    min_ttl     = 0
    default_ttl = 3600
    max_ttl     = 86400
  }

  price_class = "PriceClass_100" # US, Canada, Europe only — cheapest tier

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }

  # When no domain is set: use the free default CloudFront certificate (*.cloudfront.net)
  # When a domain is set: use the ACM certificate we provisioned
  viewer_certificate {
    cloudfront_default_certificate = var.domain_name == null ? true : null
    acm_certificate_arn            = var.domain_name != null ? aws_acm_certificate_validation.cert_validation[0].certificate_arn : null
    ssl_support_method              = var.domain_name != null ? "sni-only" : null
    minimum_protocol_version        = var.domain_name != null ? "TLSv1.2_2021" : null
  }
}

# ── Route 53 — only created when domain_name is provided ─────────────────────
data "aws_route53_zone" "hosted_zone" {
  count        = var.domain_name != null ? 1 : 0
  name         = var.hosted_zone_name
  private_zone = false
}

resource "aws_route53_record" "resume_record" {
  count   = var.domain_name != null ? 1 : 0
  zone_id = data.aws_route53_zone.hosted_zone[0].zone_id
  name    = var.domain_name
  type    = "A"

  alias {
    name                   = aws_cloudfront_distribution.resume_distribution.domain_name
    zone_id                = aws_cloudfront_distribution.resume_distribution.hosted_zone_id
    evaluate_target_health = false
  }
}
