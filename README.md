# Resume portfolio on AWS (CloudFormation)

A reference architecture for a personal resume site on AWS: a private S3 bucket behind CloudFront with origin access control, an ACM certificate, Route 53 alias records, security headers from a CloudFront response headers policy, and a GitHub Actions deploy role that uses OIDC so no AWS keys are stored.

> **Status: design and templates only.** Nothing here has been deployed or tested live yet. The templates are linted offline with cfn-lint. Every command below is written from the templates and the AWS CLI reference and is **untested**. Run them only in an AWS account you own.

## What you will have at the end

- Your resume site served over HTTPS on your own domain.
- Files in a **private** bucket: public access is blocked and the bucket policy lets your CloudFront distribution read them.
- Security headers on the responses of your distribution, with no code.
- A GitHub Actions workflow that deploys with a short-lived token and **no stored AWS key**.
- The whole thing created from two CloudFormation templates, and removed again with a clean-up.

## What is in this repository

| Path | What it is |
|---|---|
| `infrastructure/certificate.yaml` | The TLS certificate (ACM). Deploy it in **us-east-1**: to use an ACM certificate with CloudFront, you request it there. |
| `infrastructure/site.yaml` | Everything else: the private bucket and its policy, the CloudFront distribution with origin access control, the security headers, the Route 53 alias records and the deploy role for GitHub Actions. |
| `infrastructure/parameters.example.json` | The values you replace with your own. All placeholders. |
| `.github/workflows/deploy.yml` | The deploy workflow: signs in with a short-lived token, uploads the site and clears the cache. |
| `site/` | A placeholder page to deploy, so you can see the whole path work. |
| `docs/requirements.md` | What the site must do and what it must not do. |
| `docs/decisions.md` | Why each choice was made, what was rejected and the trade-offs. |

## Before you start

You need:

1. An AWS account **you own**, with a small budget alert set. Never use an employer's or a client's account.
2. A domain with an existing **public** Route 53 hosted zone. Route 53 can route to CloudFront only for public hosted zones.
3. An empty GitHub repository for your site, and the AWS CLI and [cfn-lint](https://github.com/aws-cloudformation/cfn-lint) installed on your machine.

All values in this repository (domain, zone ID, bucket name, account ID, repository) are placeholders.

## Build it yourself

### 1. Read the requirements and decisions

Start with `docs/requirements.md` and `docs/decisions.md`. It is a short read and makes the templates much easier to follow.

### 2. Check the templates without touching AWS

```sh
cfn-lint infrastructure/certificate.yaml infrastructure/site.yaml
```

This needs no account and costs nothing.

### 3. Fill in your own values

Copy `infrastructure/parameters.example.json` and replace every placeholder: your domain, the hosted zone ID, a globally unique bucket name and your GitHub repository (`owner/name`).

### 4. Create the certificate first, in us-east-1

```sh
aws cloudformation deploy \
  --region us-east-1 \
  --stack-name resume-portfolio-certificate \
  --template-file infrastructure/certificate.yaml \
  --parameter-overrides DomainName=YOUR_DOMAIN HostedZoneId=YOUR_ZONE_ID
```

The template asks ACM for a certificate with DNS validation and creates the validation record in your hosted zone (CloudFormation does this automatically only when the domain is hosted in Route 53 in your account and you use DNS validation; otherwise the stack waits until you add the record yourself). ACM can take a while to validate: after the record exists the status may stay pending for up to 30 minutes, and validation times out after 72 hours. When it is issued, read the certificate ARN from the stack outputs.

### 5. Create the site

```sh
aws cloudformation deploy \
  --region YOUR_REGION \
  --stack-name resume-portfolio-site \
  --template-file infrastructure/site.yaml \
  --capabilities CAPABILITY_NAMED_IAM \
  --parameter-overrides \
    DomainName=YOUR_DOMAIN \
    HostedZoneId=YOUR_ZONE_ID \
    CertificateArn=THE_CERTIFICATE_ARN \
    SiteBucketName=YOUR_UNIQUE_BUCKET_NAME \
    GitHubRepository=YOUR_GITHUB_USER/YOUR_REPO \
    GitHubBranch=main
```

If your account already has a GitHub OIDC provider, also pass its ARN as `ExistingGitHubOidcProviderArn=...`: an account can hold only one provider per URL. The certificate ARN is passed as a parameter, not imported, because the two stacks are in different Regions and CloudFormation exports are limited to one Region.

### 6. Tell GitHub where to deploy

In your GitHub repository, set these four repository variables, using the stack outputs: `AWS_REGION`, `DEPLOY_ROLE_ARN`, `SITE_BUCKET` and `DISTRIBUTION_ID`. Check the action versions in `.github/workflows/deploy.yml` against their current documentation before you trust the workflow.

### 7. Push, then look

Push the `site/` folder to `main`. The workflow uploads the files and asks CloudFront to refresh its cache. Open your domain. Then check that the bucket refuses direct requests while the same file is served through your domain.

## Clean up afterwards

1. Empty the site bucket completely, including every object version and delete marker (versioning is on; emptying the bucket first is this project's own reasoning, not a sourced rule), then delete the site stack.
2. Delete the certificate stack in us-east-1.
3. If you created a Route 53 hosted zone just for this, delete it too: Route 53 lists a monthly price per hosted zone ($0.50 for each of the first 25 hosted zones).
4. Look at the billing page the next day to confirm nothing is still running.

## Limits

No WAF, no logging, a single sample page. Certificate issuance and DNS validation depend on an existing public zone. Live behaviour is untested until you deploy it yourself, and no cost figures are stated here: use the cost estimator on the project page.

License: to be chosen by the repository owner.
