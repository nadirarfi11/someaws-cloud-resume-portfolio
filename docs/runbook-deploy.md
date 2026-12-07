# Deploy runbook

Run from the `terraform/` folder. Nothing here has been run against a real account yet: treat the first run as a test.

## Before you start
- You own the AWS account and your credentials are set (`aws sts get-caller-identity` shows the account you expect).
- A **public** Route 53 hosted zone for your domain exists in that account, and the domain's name servers at your registrar are the zone's (see [troubleshooting](troubleshooting.md)).
- `terraform.tfvars` exists and holds your own values (copy `terraform.tfvars.example`).

## Steps
1. `terraform init` downloads the AWS provider. Expect "Terraform has been successfully initialized".
2. `terraform plan` lists what will be created: the bucket and its settings, the certificate and its validation records, the CloudFront distribution and policies, two alias records, the OIDC provider (unless you gave an existing one) and the deploy role. Read it. Nothing is changed yet.
3. `terraform apply`, then type `yes`. The certificate is requested in us-east-1 and validated through DNS, which usually takes a few minutes; the CloudFront distribution then takes several more minutes to deploy.
4. `terraform output` shows the site URL, the distribution ID, the bucket, the deploy role ARN and the certificate ARN.
5. Upload the sample site and clear the cache (commands in the README).
6. Check the result (commands in the README).

## If it stops halfway
Run `terraform apply` again: it continues from the state. If the certificate times out, check that your name servers point at the hosted zone.
