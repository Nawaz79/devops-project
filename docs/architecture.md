# Architecture

```mermaid
flowchart TD
    Dev[Developer] --> Git[GitHub Repository]
    Git --> Actions[GitHub Actions]
    Actions --> Tests[Tests and Security Scans]
    Tests --> ECR[Amazon ECR]
    Actions --> OIDC[AWS IAM OIDC Role]
    OIDC --> SSM[AWS Systems Manager]
    SSM --> EC2[EC2 - Docker Compose]
    ECR --> EC2
    EC2 --> Flask[Flask API]
    Flask --> DB[(PostgreSQL)]
    EC2 --> CW[CloudWatch / EC2 Metrics]
    User[Internet User] -->|HTTP :80| Flask
```

## Design decisions

- Terraform provisions a VPC, public subnet, Internet Gateway, security group, ECR repository, EC2 instance and IAM instance profile.
- EC2 uses Systems Manager instead of requiring an inbound SSH rule.
- GitHub Actions uses OIDC to assume an AWS IAM role; no static AWS access keys are stored in GitHub.
- The Flask API and PostgreSQL run as separate containers on one EC2 instance for a low-cost learning deployment.
- PostgreSQL is not exposed publicly.
- Production secrets are read from SSM Parameter Store SecureString at deployment time.
- This single-instance design is for a portfolio/lab environment, not a highly available production system.
