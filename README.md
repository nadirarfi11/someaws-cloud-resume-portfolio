# someaws-cloud-resume-portfolio

A reference architecture, in Terraform, for a personal resume site on AWS: a **private** S3 bucket behind CloudFront with origin access control, an ACM certificate, Route 53 alias records, security headers from a CloudFront response headers policy, and a GitHub Actions deploy role that uses OIDC, so **no AWS key is stored anywhere**.

It is the code that goes with the SomeAWS Cloud videos on this design. Every value in it is a placeholder: you bring your own domain, account and repository.

> **Cost warning.** Applying this creates real AWS resources in your account (a CloudFront distribution, an S3 bucket, a certificate, DNS records, an IAM role) and you pay for what you use. Use an account you own, and read [the teardown](#remove-everything) before you start.

> **Status: written and checked offline, not yet applied in a real account.** `terraform fmt` and `terraform validate` pass. No one has run `terraform plan` or `apply` against AWS yet, so live behaviour is untested (see [Limits](#limits)). Treat the first apply as a test, in a sandbox account.

## What you will have at the end

- Your resume site served over HTTPS on your own domain.
- Files in a private bucket: public access is blocked and the bucket policy lets only your CloudFront distribution read them.
- Security headers on the responses, with no code.
- A GitHub Actions workflow that deploys with a short-lived token and no stored AWS key.
- Everything created from one Terraform configuration, and removed again by `terraform destroy`.

## What you need before you start

1. **An AWS account you own,** and credentials the Terraform AWS provider can use (for example an `AWS_PROFILE`) that may create the resources above. An administrator profile in a sandbox account is the simplest.
2. **A domain with a public Route 53 hosted zone** in that account. If you bought the domain elsewhere, point its name servers at the hosted zone, or the certificate never validates (see [troubleshooting](docs/troubleshooting.md)).
3. **A GitHub repository** that will hold your site (a fork or copy of this one). The deploy role trusts exactly one repository and one branch.
4. **Terraform 1.6 or newer** ([install](https://developer.hashicorp.com/terraform/install)). The AWS provider is downloaded by `terraform init`.

Optional, only for the offline checks: Python 3.9+, `git`, `shellcheck`, and `checkov` (installed by `scripts/check.sh --setup`).

## What is in this repository

| Path | What it is |
|---|---|
| `terraform/` | The whole infrastructure: `bucket.tf`, `certificate.tf`, `cdn.tf`, `dns.tf`, `deploy_role.tf`, `variables.tf`, `outputs.tf`, and `terraform.tfvars.example`. |
| `site/` | A small fictional resume (Jordan Example) to deploy, so you can see the whole path work. Change the "Currently" line, push, and watch it go live. |
| `.github/workflows/deploy.yml` | Optional: keeps the site updated after you push, with a short-lived token. |
| `.github/workflows/checks.yml` | Runs `scripts/check.sh` on every pull request and push. No AWS access. |
| `scripts/` | `check.sh` (offline checks), `secret-scan.sh` and `account-id-scan.sh`. |
| `tests/` | Offline tests. Nothing in them touches AWS. |
| `docs/` | Requirements, decisions, the [deploy runbook](docs/runbook-deploy.md), the [teardown runbook](docs/runbook-teardown.md) and [troubleshooting](docs/troubleshooting.md). |
| `showcase/` | The animated slides, scenes and concept cards used in the videos (not needed to deploy). |

## Deploy

```sh
cd terraform
cp terraform.tfvars.example terraform.tfvars
# edit terraform.tfvars: replace every placeholder with your own value
terraform init
terraform plan      # read it: it lists everything that will be created
terraform apply
```

`terraform apply` also requests the certificate in us-east-1 and creates its DNS validation records, then waits until the certificate is issued. That usually takes a few minutes. Details and expected output are in the [deploy runbook](docs/runbook-deploy.md).

Then upload the sample site:

```sh
aws s3 sync ../site "s3://$(terraform output -raw site_bucket)" --delete
aws cloudfront create-invalidation --distribution-id "$(terraform output -raw distribution_id)" --paths "/*"
```

### Tell GitHub where to deploy (optional)

Set these as **repository variables** in your GitHub repository, from the outputs, so `.github/workflows/deploy.yml` can deploy on every push to your branch:

| Variable | Value |
|---|---|
| `AWS_REGION` | the `aws_region` you chose |
| `DEPLOY_ROLE_ARN` | `terraform output -raw deploy_role_arn` |
| `SITE_BUCKET` | `terraform output -raw site_bucket` |
| `DISTRIBUTION_ID` | `terraform output -raw distribution_id` |

The branch in the workflow must match `github_branch` in your settings, or the role's trust policy refuses the deploy.

## Check the result

Replace `YOUR_DOMAIN`, `YOUR_BUCKET` and `YOUR_REGION`. These commands are written from the design and have not been run against a real deployment yet.

```sh
curl -sI https://YOUR_DOMAIN/                                          # expect HTTP 200 and the security headers
curl -sI https://YOUR_BUCKET.s3.YOUR_REGION.amazonaws.com/index.html  # expect HTTP 403: the bucket refuses direct requests
```

Open `https://YOUR_DOMAIN/` in a browser: you should see the demo resume (a fictional "Jordan Example") over HTTPS.

## Remove everything

A versioned bucket cannot be destroyed while it holds files, so teardown has one extra step:

```sh
cd terraform
# in terraform.tfvars set: force_destroy = true
terraform apply     # only updates the bucket setting
terraform destroy
```

Look at your AWS billing page the next day to confirm nothing is still running. More in the [teardown runbook](docs/runbook-teardown.md).

## State, settings and secrets

- `terraform.tfvars` and the state files are git-ignored. **Never commit them.** The state holds resource IDs and your account ID.
- Terraform keeps its state locally by default. If more than one person will run it, add a remote backend (for example an S3 bucket with locking) before you start.
- There are no secrets in this configuration: the deploy uses a short-lived OIDC token, and no key is stored in GitHub or AWS.

## Run the offline checks

```sh
scripts/check.sh --setup   # once; the only step that uses the network
scripts/check.sh
```

It runs `terraform fmt -check`, `terraform init -backend=false` and `terraform validate`, `checkov` on the Terraform and the workflows, `shellcheck`, the tests, a secret scan and an account ID scan (files and git history). It never calls AWS.

## Limits

No WAF, no access logging and no geo restriction, on purpose: a web ACL has a monthly price that a personal resume site does not need, and logging needs a second bucket. There is a single sample page. Certificate issuance and DNS validation depend on an existing public hosted zone. Two behaviours are marked UNVERIFIED in the code and are worth confirming after your first deploy: whether a missing key reaches CloudFront as 403 or 404, and that the deploy role needs no `s3:GetObject`.

## License

To be chosen by the repository owner before publishing.
