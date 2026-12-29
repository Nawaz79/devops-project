# Flask DevSecOps Deployment on AWS

A hands-on DevOps/DevSecOps portfolio project that packages a Flask REST API with PostgreSQL and deploys it to AWS using Terraform, Docker, GitHub Actions, Amazon ECR, IAM OIDC and Systems Manager.

> **Project status:** Deployed and verified on AWS (Mumbai, ap-south-1) in December 2026 through GitHub Actions. This is a lab deployment and may be shut down to save cost. A CloudWatch dashboard and CPU alarm with email notification are defined in Terraform.

## Technology stack

- Python / Flask / PostgreSQL
- Docker / Docker Compose
- AWS VPC, EC2, IAM, ECR, Systems Manager, SSM Parameter Store
- Terraform
- GitHub Actions with OIDC
- Gitleaks, pip-audit, Trivy, Ruff and pytest

## Architecture

![Architecture](docs/screenshots/architecture.png)

See [docs/architecture.md](docs/architecture.md).

## Screenshots

### AWS deployment

![Successful pipeline run](docs/screenshots/aws-pipeline.png)

![EC2 instance running](docs/screenshots/aws-ec2.png)

![Health check](docs/screenshots/aws-health.png)

![Database health check](docs/screenshots/aws-db-health.png)

![Creating and reading a user on the deployed API](docs/screenshots/aws-users.png)

![CloudWatch dashboard](docs/screenshots/aws-dashboard.png)

![CloudWatch CPU alarm in OK state](docs/screenshots/aws-alarm.png)

### Local run

Output captured from a local run (Gunicorn and PostgreSQL), rendered as images.

![API responses](docs/screenshots/local-api.png)

![Lint, tests and dependency audit](docs/screenshots/local-tests.png)

## Repository structure

```text
app/                    Flask API and database initialization SQL
tests/                  Unit tests
terraform/              AWS infrastructure as code
scripts/                Local setup and EC2 deployment scripts
.github/workflows/      CI, security scanning and deployment workflows
docs/                   Architecture, deployment and troubleshooting
Dockerfile              Non-root Flask container image
compose.yaml            Local development stack
compose.prod.yaml       Production Compose reference
```

## Run locally

```bash
cp .env.example .env
# Edit .env and set a strong password.
docker compose up -d --build
```

Test:

```bash
curl http://localhost:5002/health
curl http://localhost:5002/db-health
```

Create a user:

```bash
curl -X POST http://localhost:5002/users   -H 'Content-Type: application/json'   -d '{"name":"Nawaz","email":"nawaz@example.com"}'
```

Stop containers without deleting database data:

```bash
docker compose down
```

## CI and security

- CI runs Ruff, pytest and a Docker build.
- On pushes to `main`, deployment waits for CI and security checks to pass.
- Security workflow scans secrets, Python dependencies and the container image.
- Deployment workflow is intentionally disabled until `AWS_DEPLOY_ENABLED=true` is configured and the OIDC/IAM setup is complete.

## AWS deployment

Follow [docs/deployment.md](docs/deployment.md) in order. Check AWS Free Tier/credits and create a billing budget alert before provisioning resources.

## Security notes

- Never commit `.env`, AWS credentials, private keys or Terraform state.
- PostgreSQL is not published to the internet.
- EC2 uses Systems Manager; SSH is disabled by default.
- GitHub uses OIDC rather than long-lived AWS access keys.
- Production database values are retrieved from SSM Parameter Store SecureString.
- This is a learning/portfolio architecture with one EC2 instance and one-host PostgreSQL. It is not a highly available production design.

## Roadmap

- [x] Containerized Flask application
- [x] PostgreSQL persistence
- [x] Local Docker Compose environment
- [x] Terraform infrastructure template
- [x] CI, security and deployment workflow templates
- [x] AWS resources provisioned and validated
- [x] OIDC deployment verified
- [x] Public health endpoint verified
- [x] CloudWatch dashboards/alarms configured

## License

MIT. See [LICENSE](LICENSE).
