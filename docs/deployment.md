# Deployment guide

## 1. Local validation

```bash
cp .env.example .env
# Edit .env and set a strong password.
docker compose up -d --build
curl http://localhost:5002/health
curl http://localhost:5002/db-health
docker compose down
```

The named PostgreSQL volume is retained by `docker compose down`. Do not use `-v` unless you intend to delete local database data.

## 2. AWS authentication

Configure AWS CLI using IAM Identity Center if your account has it enabled:

```bash
aws configure sso
aws sso login --profile devops-lab
aws sts get-caller-identity --profile devops-lab
```

If IAM Identity Center is not configured, create a least-privilege IAM deployment role/user through the AWS Console. Do not put credentials in this repository.

## 3. Terraform

```bash
cd terraform
cp terraform.tfvars.example terraform.tfvars
terraform init
terraform fmt -recursive
terraform validate
terraform plan
terraform apply
```

Review the plan and AWS pricing/Free Tier eligibility before approving `apply`. Save the outputs:

```bash
terraform output
```

Terraform state can contain sensitive infrastructure data. Keep it local and out of Git for this initial lab. For team use, configure an encrypted S3 backend with state locking before sharing the project.

## 4. Store database configuration in Parameter Store

Create three SecureString parameters in the same AWS Region as the EC2 instance:

- `/devops-flask/dev/POSTGRES_DB`
- `/devops-flask/dev/POSTGRES_USER`
- `/devops-flask/dev/POSTGRES_PASSWORD`

Example (replace values locally; do not commit them):

```bash
aws ssm put-parameter --name /devops-flask/dev/POSTGRES_DB --type SecureString --value 'devopsdb' --overwrite
aws ssm put-parameter --name /devops-flask/dev/POSTGRES_USER --type SecureString --value 'devopsuser' --overwrite
aws ssm put-parameter --name /devops-flask/dev/POSTGRES_PASSWORD --type SecureString --value 'REPLACE_WITH_LONG_RANDOM_PASSWORD' --overwrite
```

The EC2 instance role needs permission to read these parameters. For a production-grade setup, use a customer-managed KMS key and narrowly scope decrypt permissions.

## 5. GitHub OIDC

Create an IAM OIDC provider for `token.actions.githubusercontent.com` if your AWS account does not already have it. Create a role trusted only by this repository and the `main` branch. Attach a policy allowing:
- ECR push operations on this repository.
- `ssm:SendCommand` to the intended EC2 instance and `AWS-RunShellScript` document.
- `ssm:GetCommandInvocation` for deployment status.

Do not use `AdministratorAccess`. The exact IAM policy should be restricted to your account, region, repository and instance.

## 6. GitHub repository variables

Add these under Settings → Secrets and variables → Actions → Variables:

- `AWS_DEPLOY_ENABLED` = `true` (only after all setup is complete)
- `AWS_GITHUB_ROLE_ARN` = IAM role ARN for GitHub OIDC
- `AWS_REGION` = your chosen region, e.g. `ap-south-1`
- `AWS_ACCOUNT_ID` = your 12-digit account ID
- `ECR_REPOSITORY` = `devops-flask`
- `EC2_INSTANCE_ID` = Terraform `instance_id` output

No static AWS access key is required.

## 7. Validate deployment

After the workflow succeeds, open:

```text
http://YOUR_EC2_PUBLIC_IP/health
http://YOUR_EC2_PUBLIC_IP/db-health
```

## 8. Cost control and cleanup

EC2, EBS storage, public IPv4 addresses, data transfer and ECR storage may incur charges depending on your account's Free Tier/credits and usage. Set an AWS Budget alert before provisioning.

When finished, run `terraform destroy` from the same Terraform directory after confirming you no longer need the instance. This deletes infrastructure but does not necessarily delete separately stored SSM parameters or ECR images. Delete those separately if desired. Back up any database data first.
