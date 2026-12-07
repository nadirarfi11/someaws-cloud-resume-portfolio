# Private bucket: public access is blocked, and the bucket policy lets only this CloudFront distribution read it.
# No access logging on purpose (see the README, Limits): it would need a second bucket and a policy for the log writer.
resource "aws_s3_bucket" "site" {
  #checkov:skip=CKV_AWS_18: No access logging on purpose (README, Limits): it needs a second bucket and a policy for the log writer.
  #checkov:skip=CKV_AWS_144: No cross-region replication: a personal resume site can be redeployed from the repository.
  #checkov:skip=CKV_AWS_145: SSE-S3 (AES256) is enough here and free; SSE-KMS adds a key policy and a per-request cost.
  #checkov:skip=CKV2_AWS_61: Old versions are kept so a bad deploy can be rolled back; add a lifecycle rule if storage grows.
  #checkov:skip=CKV2_AWS_62: No event notifications are needed for static files.
  bucket        = var.site_bucket_name
  force_destroy = var.force_destroy
  tags          = var.tags
}

resource "aws_s3_bucket_public_access_block" "site" {
  bucket                  = aws_s3_bucket.site.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# With origin access control, Object Ownership should be "Bucket owner enforced" (the default).
resource "aws_s3_bucket_ownership_controls" "site" {
  bucket = aws_s3_bucket.site.id

  rule {
    object_ownership = "BucketOwnerEnforced"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "site" {
  bucket = aws_s3_bucket.site.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_versioning" "site" {
  bucket = aws_s3_bucket.site.id

  versioning_configuration {
    status = "Enabled"
  }
}

# Allow the CloudFront service principal to read objects, but only on behalf of THIS distribution.
data "aws_iam_policy_document" "site_bucket" {
  statement {
    sid       = "AllowCloudFrontServicePrincipalReadOnly"
    effect    = "Allow"
    actions   = ["s3:GetObject"]
    resources = ["${aws_s3_bucket.site.arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [aws_cloudfront_distribution.site.arn]
    }
  }
}

resource "aws_s3_bucket_policy" "site" {
  bucket = aws_s3_bucket.site.id
  policy = data.aws_iam_policy_document.site_bucket.json

  depends_on = [aws_s3_bucket_public_access_block.site]
}
