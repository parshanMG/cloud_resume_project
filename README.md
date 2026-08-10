# Cloud Resume Challenge ☁️

My resume, hosted as a fully serverless website on AWS — with a live visitor counter, infrastructure defined as code in Terraform, and automated CI/CD through GitHub Actions.

## Architecture

```mermaid
flowchart LR
    User([Visitor]) --> CF[CloudFront]
    CF --> S3[(S3 Static Site)]
    User -->|GET /count| APIGW[API Gateway]
    APIGW --> Lambda[Lambda - Python]
    Lambda --> DDB[(DynamoDB)]
```

| Layer | Technology |
|---|---|
| Frontend | HTML, CSS, vanilla JavaScript |
| CDN & Hosting | CloudFront + S3 (HTTPS via ACM, optional Route 53 custom domain) |
| API | API Gateway (HTTP API) with CORS |
| Compute | AWS Lambda (Python 3.12) |
| Database | DynamoDB (on-demand, atomic counter) |
| IaC | Terraform (remote state in S3 with locking) |
| CI/CD | GitHub Actions |

## How It Works

1. **Frontend** — [index.html](frontend/index.html) and assets are hosted on S3 behind CloudFront. On page load, [counter.js](frontend/counter.js) calls the visitor counter API and displays the result.
2. **Backend** — [lambda_function.py](backend/lambda_function.py) atomically increments the counter in DynamoDB using an `ADD` update expression (safe under concurrent requests) and returns the new count as JSON.
3. **Infrastructure** — Everything is provisioned by [Terraform](terraform/main.tf), split into a [frontend module](terraform/modules/frontend/main.tf) (S3, CloudFront, ACM, Route 53) and a [backend module](terraform/modules/backend/main.tf) (DynamoDB, Lambda, API Gateway, least-privilege IAM).
4. **CI/CD** — Pushing to `main` triggers GitHub Actions:
   - [frontend.yml](.github/workflows/frontend.yml) injects the API URL into `counter.js`, syncs files to S3, and invalidates the CloudFront cache.
   - [backend.yml](.github/workflows/backend.yml) runs the pytest suite, then applies Terraform to deploy Lambda changes. If tests fail, nothing is deployed.

## Project Structure

```
├── .github/workflows/   # CI/CD pipelines (frontend + backend)
├── frontend/            # Static site: HTML, CSS, JS visitor counter
├── backend/             # Lambda function + pytest test suite
└── terraform/           # Infrastructure as Code
    ├── bootstrap/       # One-time setup: S3 state bucket + lock table
    └── modules/         # Reusable frontend & backend modules
```

## Deployment

### Prerequisites

- AWS account + credentials configured (`aws configure`)
- Terraform >= 1.5
- Python 3.12 (for running tests locally)

### 1. Bootstrap remote state (one time)

```bash
cd terraform/bootstrap
terraform init
terraform apply -var="state_bucket_name=<your-unique-bucket-name>"
```

### 2. Deploy infrastructure

```bash
cd terraform
cp backend.hcl.example backend.hcl   # fill in your state bucket details
cp example.tfvars terraform.tfvars   # fill in your bucket name (and domain, if any)
terraform init -backend-config=backend.hcl
terraform apply
```

### 3. Wire up the frontend

Grab the API endpoint from the outputs:

```bash
terraform output api_gateway_url
```

Either replace `__API_GATEWAY_URL__` in [counter.js](frontend/counter.js) manually, or store it as the `API_GATEWAY_URL` GitHub secret and let the CI/CD pipeline inject it on every deploy.

### GitHub Actions secrets

| Secret | Value |
|---|---|
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | IAM credentials for deployments |
| `S3_BUCKET_NAME` | Frontend bucket name |
| `CLOUDFRONT_DISTRIBUTION_ID` | For cache invalidation |
| `API_GATEWAY_URL` | Visitor counter endpoint |

## Testing

```bash
pip install pytest boto3
pytest backend/tests/ -v
```

The suite mocks DynamoDB and verifies the Lambda handler's status code, JSON body, integer count conversion, and CORS headers.

## Design Highlights

- **Atomic counter** — DynamoDB `ADD` expression prevents race conditions from concurrent visitors.
- **Least-privilege IAM** — Lambda can only `GetItem`/`UpdateItem` on its own table.
- **Cost-conscious** — on-demand DynamoDB, cheapest CloudFront price class, 14-day log retention; runs comfortably within the free tier.
- **Safe state management** — versioned, encrypted S3 backend with state locking, and `ignore_changes` so deploys never reset the visitor count.
