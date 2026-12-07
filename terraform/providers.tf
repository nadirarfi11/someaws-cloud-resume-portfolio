# The site, the bucket and the deploy role live in the Region you choose.
provider "aws" {
  region = var.aws_region
}

# A certificate used with CloudFront has to be requested in us-east-1, whichever Region holds your bucket.
provider "aws" {
  alias  = "us_east_1"
  region = "us-east-1"
}
