# Flask DevSecOps Deployment on AWS

A Flask REST API with PostgreSQL, built, scanned and deployed to AWS automatically. The application is deliberately small so the focus stays on infrastructure, CI/CD, security, deployment and monitoring.

> **Project status:** The first version (single server with a PostgreSQL container) was deployed and verified on AWS in December 2026; the screenshots below are from it. The current code adds a load balancer, HTTPS through CloudFront, RDS, remote state and the CloudWatch agent, and **has not been deployed yet**.

## Highlights

- Infrastructure as code with **Terraform**
- Dockerized Flask app served by **Gunicorn** as a non-root user
- **GitHub Actions** pipeline: deployment runs only after tests and security scans pass
- Keyless AWS login using **GitHub OIDC**
- Deployment through **AWS Systems Manager**, with SSH closed by default
- Images stored in **Amazon ECR** with immutable tags
- **CloudWatch** dashboard and CPU alarm with email notification

## Architecture

![Architecture](docs/screenshots/architecture.png)

More detail in [docs/architecture.md](docs/architecture.md).

## How a change reaches production

1. A push to `main` starts the **Deploy to AWS** workflow.
2. CI runs Ruff, pytest and a Docker build.
3. Security jobs run Gitleaks (secrets), pip-audit (dependencies) and Trivy (container image).
4. If all pass, GitHub gets temporary AWS credentials through OIDC.
5. The image is built, tagged with the commit ID and pushed to ECR.
6. Systems Manager runs `scripts/deploy-on-ec2.sh` on the server.
7. The script reads database settings from Parameter Store, creates the table, starts the app and checks `/db-health`.

## AWS resources

| Resource | Purpose |
|---|---|
| VPC with two public and two private subnets | Networking |
| CloudFront | HTTPS entry point |
| Application Load Balancer | Health checks and routing; accepts CloudFront only |
| EC2 `t3.micro` | Runs the app container; accepts the load balancer only |
| RDS PostgreSQL | Database in private subnets |
| ECR repository | Stores Docker images |
| S3 bucket | Terraform state with locking |
| CloudWatch agent, alarms, dashboard, SNS | CPU, memory, disk and alerts |

The state bucket and GitHub OIDC role are created separately, not by Terraform.

## API

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/` | Service information |
| GET | `/health` | Application health |
| GET | `/db-health` | Database connectivity |
| GET, POST | `/users` | List or create users |
| PUT, DELETE | `/users/<id>` | Update or delete a user |

## Security

- No long-lived AWS keys stored in GitHub
- RDS is private and reachable only from the application server
- Database password kept as a SecureString in SSM Parameter Store
- Secret, dependency and image scans on every deployment
- Encrypted EC2 disk

## Screenshots

### Pipeline
![Successful pipeline run](docs/screenshots/aws-pipeline.png)

### Server
![EC2 instance running](docs/screenshots/aws-ec2.png)

### Running application
![Health check](docs/screenshots/aws-health.png)

![Database health check](docs/screenshots/aws-db-health.png)

![Creating and reading a user](docs/screenshots/aws-users.png)

### Monitoring
![CloudWatch dashboard](docs/screenshots/aws-dashboard.png)

![CloudWatch CPU alarm](docs/screenshots/aws-alarm.png)

## Challenges and fixes

| Problem | Fix |
|---|---|
| First deployment failed: the health check ran before the app was ready | Added `--retry-all-errors` to the check |
| Amazon Linux 2023 Docker setup needed the Compose plugin | Server startup script installs it and verifies the checksum |
| Security workflow referenced a Trivy action tag that did not exist | Updated to a valid version |
| Newer repositories use a different OIDC subject format | IAM trust policy uses the owner and repository IDs |

## Repository structure

```text
app/                 Flask API and database schema
tests/               Unit tests
terraform/           AWS infrastructure and monitoring
scripts/             Local setup and deployment scripts
.github/workflows/   CI, security and deployment pipelines
docs/                Architecture, deployment and troubleshooting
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

## Deploy to AWS

Follow [docs/deployment.md](docs/deployment.md). Set a budget alert first, and run `terraform destroy` when finished.

## Limitations and next steps

This is a learning setup: it runs one application server, the database is in a single zone, and traffic between CloudFront and the load balancer is HTTP.

Next improvements: an Auto Scaling group across two zones, a custom domain with end-to-end HTTPS, and a multi-AZ database.

## License

MIT. See [LICENSE](LICENSE).
