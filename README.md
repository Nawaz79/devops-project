# Flask DevSecOps Deployment on AWS

A Flask REST API with PostgreSQL, built, scanned and deployed to AWS automatically. The application is deliberately small so the focus stays on infrastructure, CI/CD, security, deployment and monitoring.

> **Project status:** Deployed and verified on AWS (Mumbai, ap-south-1) in December 2026 through GitHub Actions. It is a lab deployment and may be shut down to save cost.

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
7. The script reads database settings from Parameter Store, starts the containers and checks `/health`.

## AWS resources

| Resource | Purpose |
|---|---|
| VPC `10.20.0.0/16`, public subnet, Internet Gateway | Networking |
| Security group | Allows HTTP on port 80; SSH is optional and off by default |
| EC2 `t3.micro` (Amazon Linux 2023) | Runs the app and database containers |
| ECR repository | Stores Docker images |
| IAM role for EC2 | Pull images, read parameters, use Systems Manager |
| SNS topic, CloudWatch alarm and dashboard | Monitoring and alerts |

The GitHub OIDC role and the Parameter Store values are created separately, not by Terraform.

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
- PostgreSQL is not exposed to the internet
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

This is a learning setup, not a production design: one server, the database runs in a container on it, and traffic is HTTP only.

Next improvements: HTTPS behind a load balancer, managed RDS database, remote Terraform state in S3, and memory and disk metrics through the CloudWatch agent.

## License

MIT. See [LICENSE](LICENSE).
