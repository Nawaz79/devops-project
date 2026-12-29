# 🚀 Flask DevSecOps Deployment on AWS

A Flask REST API with PostgreSQL, built, scanned and deployed to AWS automatically. The application is deliberately small so the focus stays on infrastructure, CI/CD, security, deployment and monitoring.

> **Project status:** Deployed and verified on AWS (Mumbai, ap-south-1) in December 2026, including the load balancer, CloudFront HTTPS, RDS, S3 remote state and CloudWatch agent. It is a lab environment and is shut down when not in use to save cost.

## 📌 Highlights

- Infrastructure as code with **Terraform**
- Dockerized Flask app served by **Gunicorn** as a non-root user
- **GitHub Actions** pipeline: deployment runs only after tests and security scans pass
- Keyless AWS login using **GitHub OIDC**
- Deployment through **AWS Systems Manager**, with SSH closed by default
- Images stored in **Amazon ECR** with immutable tags
- **Helm chart** tested on Kubernetes (`kind`) in CI
- **CloudWatch** dashboard and CPU alarm with email notification

## 🏗️ Architecture

![Architecture](docs/screenshots/architecture.png)

More detail in [docs/architecture.md](docs/architecture.md).

## 🔄 How a change reaches production

1. A push to `main` starts the **Deploy to AWS** workflow.
2. CI runs Ruff, pytest and a Docker build.
3. Security jobs run Gitleaks (secrets), pip-audit (dependencies) and Trivy (container image).
4. If all pass, GitHub gets temporary AWS credentials through OIDC.
5. The image is built, tagged with the commit ID and pushed to ECR.
6. Systems Manager runs `scripts/deploy-on-ec2.sh` on the server.
7. The script reads database settings from Parameter Store, creates the table, starts the app and checks `/db-health`.

## ☁️ AWS resources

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

## 🔌 API

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/` | Service information |
| GET | `/health` | Application health |
| GET | `/db-health` | Database connectivity |
| GET, POST | `/users` | List or create users |
| PUT, DELETE | `/users/<id>` | Update or delete a user |

## 🔐 Security

- No long-lived AWS keys stored in GitHub
- RDS is private and reachable only from the application server
- Database password kept as a SecureString in SSM Parameter Store
- Secret, dependency and image scans on every deployment
- Encrypted EC2 disk

## 📸 Screenshots

### ⚙️ Pipeline
![Successful pipeline run](docs/screenshots/aws-pipeline.png)

### 🌐 HTTPS through CloudFront
![Database health check over HTTPS](docs/screenshots/aws-db-health.png)

![Creating and reading a user](docs/screenshots/aws-users.png)

### 🗄️ Load balancer and database
![Healthy load balancer target](docs/screenshots/aws-target-group.png)

![RDS PostgreSQL available](docs/screenshots/aws-rds.png)

### 📊 Monitoring
![CloudWatch dashboard with CPU, network, status, memory and disk](docs/screenshots/aws-dashboard.png)

## ☸️ Kubernetes

The app is also packaged as a Helm chart in `k8s/chart`, with 2 replicas, rolling updates, readiness and liveness probes, and CPU-based autoscaling (2 to 5 pods). The [Kubernetes test](.github/workflows/kubernetes.yml) workflow installs it on a temporary `kind` cluster and tests the API.

![Rolling update and autoscaler on a kind cluster](docs/screenshots/k8s-rollout.png)

This is tested in CI only; the AWS deployment does not use Kubernetes. The chart's PostgreSQL has no persistent storage.

To run it locally with Docker, kind and Helm:

```bash
kind create cluster
docker build -t devops-flask-app:local .
kind load docker-image devops-flask-app:local
helm install flask k8s/chart --set db.password=choose-a-password --set-file initSql=app/init.sql --wait
kubectl port-forward service/flask 8080:80
```

Autoscaling also needs metrics-server installed in the cluster.

## 🧩 Challenges and fixes

| Problem | Fix |
|---|---|
| First deployment failed: the health check ran before the app was ready | Added `--retry-all-errors` to the check |
| Amazon Linux 2023 Docker setup needed the Compose plugin | Server startup script installs it and verifies the checksum |
| Security workflow referenced a Trivy action tag that did not exist | Updated to a valid version |
| Newer repositories use a different OIDC subject format | IAM trust policy uses the owner and repository IDs |

## 📁 Repository structure

```text
app/                 Flask API and database schema
tests/               Unit tests
terraform/           AWS infrastructure and monitoring
k8s/                 Helm chart
scripts/             Local setup and deployment scripts
.github/workflows/   CI, security and deployment pipelines
docs/                Architecture, deployment and troubleshooting
```

## 💻 Run locally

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

## 🚢 Deploy to AWS

Follow [docs/deployment.md](docs/deployment.md). Set a budget alert first, and run `terraform destroy` when finished.

## 🔭 Limitations and next steps

This is a learning setup: it runs one application server, the database is in a single zone, and traffic between CloudFront and the load balancer is HTTP.

Next improvements: an Auto Scaling group across two zones, a custom domain with end-to-end HTTPS, and a multi-AZ database.

## 🎯 Conclusion

This project takes a small Flask API from code to a running cloud service. Infrastructure is created with Terraform, every AWS deployment passes tests and security scans first, GitHub connects to AWS without stored keys, and CloudWatch reports the server's health. The same app is also packaged with Helm and tested on Kubernetes in CI.

The main lessons were practical: check that the app is ready before testing it, verify the versions of pipeline tools, and delete cloud resources when they are no longer needed.

## 📄 License

MIT. See [LICENSE](LICENSE).
