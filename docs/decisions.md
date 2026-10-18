# Decision log (Phase 3, DRAFT)

| ID | Decision | Alternatives | Why | Trade-off | What would change it |
|---|---|---|---|---|---|
| AD-001 | Private S3 bucket + CloudFront with OAC (C-01..C-03, R-01) | Public bucket website endpoint; OAI | OAC is the recommended way and supports all Regions and SSE-KMS (C-02); a website endpoint cannot use OAC (C-05) | A website endpoint cannot be used with OAC (C-05) and OAC does not support origin redirects by Lambda@Edge; index files are served with CloudFront's default root object | Needing S3 website redirects |
| AD-002 | ACM public certificate in us-east-1, DNS validation (C-07, C-08) | Imported third-party certificate | ACM renews it (C-08); CloudFront needs it in us-east-1 (C-07) | Needs a separate stack in us-east-1, and its ARN is passed to the site stack as a parameter | Needing a non-ACM certificate |
| AD-003 | GitHub Actions OIDC, role trust scoped to repo and branch (C-10..C-12, R-03) | Long-lived IAM user keys in secrets | No stored AWS keys (C-10) | Trust policy must be exactly right or deploys fail | Moving to another CI system |
| AD-004 | Reuse an existing OIDC provider through a variable (C-13, R-04) | Always create one | URL is unique per account; a second create fails (C-13) | One more variable | Fresh account |
| AD-005 | Response headers policy for security headers (C-14) | Headers in the origin objects; a CloudFront Function | No code needed; central (C-14) | Fewer custom rules than a function | Needing per-path logic |
| AD-006 | Route 53 alias A and AAAA to the distribution (C-15, C-16) | CNAME at a subdomain | Alias works at the root (C-15) | Needs a public hosted zone (C-16) | Zone hosted elsewhere |
| AD-007 | Plain CloudFormation, two templates (R-05) | CDK (which I use elsewhere), Terraform (not chosen for this project) | No extra tooling; the stack state lives in CloudFormation; shows the us-east-1 certificate constraint (C-07) | Verbose YAML; cross-Region values are passed as a parameter because Export and ImportValue work only within one Region (C-35) | Needing loops and abstractions (then CDK) |
