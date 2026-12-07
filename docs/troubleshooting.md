# Troubleshooting

## The certificate waits and waits
DNS validation only works when the domain's name servers are the ones of your Route 53 hosted zone. If you bought the domain at another registrar, copy the four name servers shown in the hosted zone into that registrar's settings, then wait and run `terraform apply` again.

## "BucketAlreadyExists" or a bucket name error
S3 bucket names are global. Choose another `site_bucket_name` and run again.

## Terraform wants to replace the bucket
You changed `site_bucket_name` after the first apply. That would replace the bucket. Put the old name back.

## "EntityAlreadyExists" for the GitHub OIDC provider
An account can hold only one provider for `token.actions.githubusercontent.com`. Find its ARN (IAM, Identity providers) and set `existing_github_oidc_provider_arn`, then run `terraform apply` again.

## The site returns 403 or the 404 page
The bucket is empty or has no `index.html`. Upload the site (commands in the README) and clear the cache. A missing key is expected to reach CloudFront as 403 and is shown as the 404 page.

## The deploy workflow cannot assume the role
The trust policy accepts one repository and one branch. Check `github_repository` (owner/name), `github_branch`, and that the workflow has `permissions: id-token: write` and runs on that branch.

## `terraform destroy` fails on the bucket
The bucket still holds files or versions. Set `force_destroy = true`, run `terraform apply`, then `terraform destroy` again.

## Sharing output when you ask for help
Remove your 12 digit account ID, your ARNs and your domain from anything you paste or post.
