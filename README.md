# Sledge DevOps take-home

Terraform for a small Node.js/Express API on AWS, with a GitHub Actions pipeline that tests and scans before deploying.

## Architecture

API Gateway (HTTP API) → Lambda (Express app) → S3 (private bucket) and Secrets Manager

**Why Lambda:** it's a small API with unknown traffic. Lambda costs nothing when idle and there are no servers, VPC or load balancer to manage, so the infrastructure stays small and easy to review. If traffic became steady and high, I would package the same app as a container and run it on ECS Fargate.

```
app/      Express app, Lambda handler, tests
infra/    Terraform (all resources) and the saved plan
.github/  CI pipeline
```

## How each requirement is met

| Requirement | Where | How |
|---|---|---|
| Private S3 bucket, presigned URLs | `infra/s3.tf`, `app/src/app.js` | All four Block Public Access settings on, encryption at rest. Files are only reachable through presigned URLs that expire after 5 minutes. |
| Separate least-privilege IAM roles | `infra/lambda.tf`, `infra/deploy.tf` | **App role:** read objects from this bucket, read this one secret, write its own logs. **Deploy role:** update and read this one Lambda function. No AdministratorAccess, no wildcard actions. |
| Secrets from Secrets Manager | `infra/secrets.tf`, `app/src/secrets.js` | Terraform creates the secret but does not set the value, so it never appears in code or in Terraform state. The app reads it once per cold start. |
| CloudWatch alarm on 5xx | `infra/api.tf` | Fires at 5 or more 5xx errors in 5 minutes. One error from a bad request should not page anyone. Notifies an SNS topic when it fires and when it clears. |
| Pipeline: tests, dependency scan, secret scan before deploy | `.github/workflows/ci.yml` | Tests, `npm audit`, gitleaks and Terraform checks run in parallel. Deploy needs all of them to pass. Any finding fails the run. |

## Wildcards

No wildcards in actions. Three wildcards in resources, each required by AWS:
- `arn:aws:s3:::<bucket>/*`: object permissions must name objects; this means objects in this one bucket only.
- `<log-group-arn>:*`: log streams live under the log group.
- `<api-execution-arn>/*/*`: any stage and route of this one API may invoke the function.

## Deploy pipeline and credentials

GitHub Actions gets short-lived AWS credentials through OIDC, so no AWS access keys are stored in GitHub. The deploy role only trusts the `main` branch of this repo.

The pipeline deploys application code only. Infrastructure changes go through `terraform plan`, a review, then `terraform apply`.

## Reproduce the plan

No AWS account is needed. `offline_plan` makes the provider skip its credential checks, and it is off by default.

```powershell
cd infra
terraform init
$env:AWS_ACCESS_KEY_ID = "placeholder"
$env:AWS_SECRET_ACCESS_KEY = "placeholder"
terraform plan -var offline_plan=true
```

Saved output: [`infra/plan/plan.txt`](infra/plan/plan.txt) (18 to add, 0 to change, 0 to destroy).

Run the app and tests locally:

```powershell
cd app
npm install
npm test
node src/server.js   # http://localhost:3000/health
```

## Known gaps

- Terraform state is local. A real setup needs an S3 backend with state locking.
- Jest (dev only) pulls in packages with moderate advisories. They never ship, so the audit scans production dependencies only.
- The deploy job is skipped until the `AWS_DEPLOY_ROLE_ARN` repository variable is set.
- `terraform apply` is not automated. In a team I would add a separate apply role with a manual approval step.
- No custom domain, WAF or rate limiting on the API yet.
- The SNS alert topic has no subscriber until an email or chat integration is added.
