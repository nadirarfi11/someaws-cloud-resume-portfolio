# Project definition

Status: DRAFT. Identity: Resume portfolio on AWS | ID resume-portfolio | v0.2 (Terraform).

## Functional requirements
- FR-01 Visitors reach the site over HTTPS on your own domain.
- FR-02 Site files live in a private S3 bucket; only CloudFront can read them.
- FR-03 Responses served through the distribution carry security headers (HSTS, content-type options, frame options, referrer policy).
- FR-04 The site is published by a CI workflow without stored AWS keys.
- FR-05 DNS for the domain points at the distribution with alias records (IPv4 and IPv6).
- FR-06 The whole stack is created by one Terraform root module with variables for domain, zone, bucket name and repository.

## Non-functional requirements
- NFR-SEC-01 No public bucket access; public access block on; no long-lived credentials.
- NFR-SEC-02 CI role can only write to this bucket (and refresh the CDN), only from one repository and branch.
- NFR-REL-01 Certificate renewals are managed by ACM (C-08); with DNS validation it renews while the certificate is in use and the validation record stays (C-29).
- NFR-COST-01 Runs within a small personal budget; cost drivers documented, no numbers claimed until sourced.
- NFR-OPS-01 Teardown steps documented; nothing is left running unintentionally.
- NFR-MAINT-01 The Terraform passes `terraform fmt` and `terraform validate`; variables are documented and validated.

## Scope
In: S3, CloudFront, OAC, response headers policy, ACM, Route 53 records, IAM OIDC provider and role, GitHub Actions workflow, sample site, all as Terraform. Out: see the brief.

## Assumptions and constraints
A public Route 53 hosted zone already exists for the domain (Route 53 routes to CloudFront only for public hosted zones, C-16). One GitHub OIDC provider per URL exists per account (C-13), so the code can reuse an existing one. Region for the bucket is a variable. Domain is a placeholder in all public material.

## Acceptance criteria (each needs a test; evidence supplied by whoever deploys for live checks)
- AC-01 (FR-06, NFR-MAINT-01) `terraform fmt -check` and `terraform validate` pass. Offline.
- AC-02 (FR-02, NFR-SEC-01) A direct request to the bucket URL is denied; the same object is served through the CDN. Live check.
- AC-03 (FR-01, FR-03) The response to an HTTPS request includes the configured headers (curl -I, redacted). Live check.
- AC-04 (FR-04, NFR-SEC-02) A workflow run from the allowed branch assumes the role; a run from another branch cannot. Live check.
- AC-05 (FR-05) Both A and AAAA records resolve to the distribution. Live check.
- AC-06 (NFR-OPS-01) Teardown leaves no billable resources. Live check.

## Known limitations
No WAF, no logging, single sample page, certificate and DNS validation depend on an existing zone. Live behaviour is untested until someone deploys it.
