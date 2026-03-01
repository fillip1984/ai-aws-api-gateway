# OpenTofu AWS API Gateway + Python Lambda

## About this project

I was learning opentofu, watched this youtube video to gain a better appreciation of what AI wrote.

- [Master OpenTofu: Hands-On Infrastructure as Code Automation in 4 Hours](https://youtu.be/BZ2TLtf3yFg?si=DERTbwJeLoxmHmi0)

This project provisions:

- A Python Lambda function (`GET /hello` handler)
- A `POST /policy-updates` endpoint for insurance policy update payloads (currently logs to CloudWatch)
- An API Gateway HTTP API
- IAM role/permissions so API Gateway can invoke Lambda

## Prerequisites

- [OpenTofu](https://opentofu.org/) installed
- AWS credentials configured (for example with `aws configure`)
- An AWS account with permission to create IAM, Lambda, and API Gateway resources

## Deploy

```bash
cp tofu.tfvars.example tofu.tfvars
tofu init
tofu plan -var-file="tofu.tfvars"
tofu apply -var-file="tofu.tfvars"
```

When apply completes, copy `hello_url` from outputs and test:

```bash
curl "<hello_url>"
```

Expected response:

```json
{"message":"Hello, world from Lambda!"}
```

Policy update example (`policy_updates_url` output):

```bash
curl -X POST "<policy_updates_url>" \
  -H "Content-Type: application/json" \
  -d '{
    "vehicle": {
      "make": "Toyota",
      "model": "Camry",
      "year": 2022,
      "vin": "1HGCM82633A123456"
    },
    "driver": {
      "first": "Jane",
      "last": "Doe",
      "gender": "female",
      "address": "123 Main St, Seattle, WA 98101"
    }
  }'
```

## Customize

Edit `tofu.tfvars` (created from `tofu.tfvars.example`) or override values inline:

```bash
tofu apply -var="project_name=my-api" -var="aws_region=us-west-2"
```

Tagging is applied automatically via AWS provider `default_tags`:

- `Workload` from `workload_name`
- `Project` from `project_name`
- `ManagedBy=OpenTofu`
- Plus anything in `additional_tags`

Critical tags are enforced: `Workload`, `Project`, and `ManagedBy` cannot be overridden by `additional_tags`, and `project_name` / `workload_name` cannot be empty.

## GitHub Actions

Three workflows are included:

- `.github/workflows/opentofu-deploy.yml`: deploy on push to `main` (for IaC/code changes) or manual run
- `.github/workflows/opentofu-destroy.yml`: manual destroy with explicit confirmation input (`DESTROY`)
- `.github/workflows/opentofu-pr-validate.yml`: run `tofu fmt -check` and `tofu validate` on pull requests (no deploy)

Required repository secrets:

- `AWS_ACCESS_KEY_ID`
- `AWS_SECRET_ACCESS_KEY`
- `AWS_REGION`

Before running workflows, add a `tofu.tfvars` file in the repository (you can copy from `tofu.tfvars.example` and commit non-sensitive values).

## Clean up

```bash
tofu destroy
```
