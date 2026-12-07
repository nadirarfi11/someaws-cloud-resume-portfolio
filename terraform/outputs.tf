output "site_url" {
  description = "Where the site is served."
  value       = "https://${var.domain_name}"
}

output "distribution_id" {
  description = "CloudFront distribution ID, used by the deploy workflow to refresh the cache."
  value       = aws_cloudfront_distribution.site.id
}

output "site_bucket" {
  description = "Private bucket that holds the site files."
  value       = aws_s3_bucket.site.id
}

output "deploy_role_arn" {
  description = "Role the GitHub Actions workflow assumes."
  value       = aws_iam_role.deploy.arn
}

output "certificate_arn" {
  description = "ARN of the certificate in us-east-1."
  value       = aws_acm_certificate.site.arn
}
