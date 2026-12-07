resource "aws_cloudfront_origin_access_control" "site" {
  name                              = "${var.project_name}-oac"
  description                       = "Signs requests from CloudFront to the private site bucket"
  origin_access_control_origin_type = "s3"
  signing_behavior                  = "always"
  signing_protocol                  = "sigv4"
}

# Security headers added to the responses of the behavior this policy is attached to, without code and without
# touching the origin.
resource "aws_cloudfront_response_headers_policy" "security" {
  #checkov:skip=CKV_AWS_259: HSTS is on; includeSubdomains and preload stay off until every subdomain of the domain is served over HTTPS.
  name    = "${var.project_name}-security-headers"
  comment = "HSTS, content type options, frame options and referrer policy"

  security_headers_config {
    strict_transport_security {
      access_control_max_age_sec = 31536000
      # include_subdomains is off: turn it on only if every subdomain of this domain is served over HTTPS.
      include_subdomains = false
      preload            = false
      override           = true
    }

    content_type_options {
      override = true
    }

    frame_options {
      frame_option = "DENY"
      override     = true
    }

    referrer_policy {
      referrer_policy = "strict-origin-when-cross-origin"
      override        = true
    }
  }
}

resource "aws_cloudfront_cache_policy" "static" {
  name        = "${var.project_name}-static"
  comment     = "Cache static files, forward nothing to the origin"
  default_ttl = 3600
  min_ttl     = 0
  max_ttl     = 86400

  parameters_in_cache_key_and_forwarded_to_origin {
    enable_accept_encoding_gzip   = true
    enable_accept_encoding_brotli = true

    cookies_config {
      cookie_behavior = "none"
    }

    headers_config {
      header_behavior = "none"
    }

    query_strings_config {
      query_string_behavior = "none"
    }
  }
}

# No access logging and no WAF on purpose (see the README, Limits): a web ACL has a monthly price that a personal
# resume site does not need.
resource "aws_cloudfront_distribution" "site" {
  #checkov:skip=CKV_AWS_86: No access logging on purpose (README, Limits).
  #checkov:skip=CKV_AWS_68: No WAF on purpose (README, Limits): a web ACL has a monthly price that a personal resume site does not need.
  #checkov:skip=CKV2_AWS_47: No WAF is attached, so no WAF rule set applies.
  #checkov:skip=CKV_AWS_310: One origin only: failover would need a second bucket in another Region.
  #checkov:skip=CKV_AWS_374: No geo restriction: a public resume site should be reachable from anywhere.
  enabled             = true
  is_ipv6_enabled     = true
  comment             = "${var.project_name} static site"
  default_root_object = "index.html"
  aliases             = [var.domain_name]
  tags                = var.tags

  origin {
    origin_id                = "site-bucket"
    domain_name              = aws_s3_bucket.site.bucket_regional_domain_name
    origin_access_control_id = aws_cloudfront_origin_access_control.site.id
  }

  default_cache_behavior {
    target_origin_id           = "site-bucket"
    viewer_protocol_policy     = "redirect-to-https"
    allowed_methods            = ["GET", "HEAD"]
    cached_methods             = ["GET", "HEAD"]
    compress                   = true
    cache_policy_id            = aws_cloudfront_cache_policy.static.id
    response_headers_policy_id = aws_cloudfront_response_headers_policy.security.id
  }

  # For a missing key S3 returns 404 if the caller has s3:ListBucket and 403 if not. CloudFront is granted only
  # s3:GetObject here, so a missing key is expected to arrive as 403 (UNVERIFIED: confirm after your first deploy).
  # Both map to the 404 page.
  custom_error_response {
    error_code         = 403
    response_code      = 404
    response_page_path = "/404.html"
  }

  custom_error_response {
    error_code         = 404
    response_code      = 404
    response_page_path = "/404.html"
  }

  viewer_certificate {
    acm_certificate_arn      = aws_acm_certificate_validation.site.certificate_arn
    ssl_support_method       = "sni-only"
    minimum_protocol_version = "TLSv1.2_2021"
  }

  restrictions {
    geo_restriction {
      restriction_type = "none"
    }
  }
}
