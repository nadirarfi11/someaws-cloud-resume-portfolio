# Teardown runbook

Run from the `terraform/` folder.

## Steps
1. Set `force_destroy = true` in `terraform.tfvars`. The bucket is versioned, so Terraform can only delete it together with every object and version when you ask it to.
2. `terraform apply`. This only changes the bucket setting.
3. `terraform destroy`, then type `yes`. It removes the alias records, the distribution, the bucket, the certificate and its validation records, the deploy role and (if Terraform created it) the OIDC provider.
4. Look at your AWS billing page the next day to confirm nothing is still running.

## Notes
- A CloudFront distribution is disabled and then deleted, which can take several minutes.
- If the OIDC provider was already in your account and you passed its ARN, Terraform does not delete it.
- Other things in your account that use the same GitHub OIDC provider keep working.
