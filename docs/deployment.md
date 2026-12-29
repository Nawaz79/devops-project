# Deployment guide

Run in AWS CloudShell, region Mumbai (ap-south-1). These resources cost money while they exist, so set a budget alert first.

## 1. Create

```bash
git clone https://github.com/Nawaz79/devops-project.git devops-v2
bash devops-v2/scripts/aws-up.sh
```

The script creates the S3 state bucket, runs Terraform, creates the GitHub OIDC role and prints the repository variables.

## 2. Configure GitHub

Add the printed values under Settings > Secrets and variables > Actions > Variables.

## 3. Deploy

Run the **Deploy to AWS** workflow, then open `<application URL>/db-health`.

## 4. Destroy

```bash
bash devops-v2/scripts/aws-down.sh
```
