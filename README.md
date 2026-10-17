# Resume portfolio on AWS (CloudFormation)

A reference architecture for a personal resume site on AWS: a private S3 bucket behind CloudFront with origin access control, an ACM certificate, Route 53 alias records, security headers from a CloudFront response headers policy, and a GitHub Actions deploy role that uses OIDC so no AWS keys are stored.

Status: design and templates only. Nothing here has been deployed or tested live yet.

## What is in this repository
- `infrastructure/certificate.yaml` (deploy in us-east-1) and `infrastructure/site.yaml`: CloudFormation templates. Linted offline with cfn-lint.
- `site/`: a placeholder sample page.
- `.github/workflows/deploy.yml`: example workflow (action versions to verify before use).
- `architecture/`: the draw.io source, the component notes and views.
- `docs/`: requirements and decisions.

## Before you use it
All values (domain, zone ID, bucket name, account ID, repository) are placeholders. Costs are not stated here. Read the decisions and limits first. Deploy only in an account you own; tear down what you create.

License: to be chosen by the repository owner.
