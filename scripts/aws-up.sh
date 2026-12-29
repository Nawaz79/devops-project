#!/usr/bin/env bash
# Creates the state bucket, the infrastructure and the GitHub deploy role.
set -euo pipefail
source "$(dirname "${BASH_SOURCE[0]}")/aws-common.sh"

if ! aws s3api head-bucket --bucket "$BUCKET" 2>/dev/null; then
  if aws iam get-role --role-name devops-flask-ec2-role >/dev/null 2>&1; then
    echo "Resources from the old setup still exist. Destroy them first." >&2
    exit 1
  fi
  aws s3api create-bucket --bucket "$BUCKET" \
    --create-bucket-configuration LocationConstraint="$AWS_REGION"
  aws s3api put-bucket-versioning --bucket "$BUCKET" \
    --versioning-configuration Status=Enabled
  aws s3api put-public-access-block --bucket "$BUCKET" \
    --public-access-block-configuration \
    BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
fi

if ! grep -qs alert_email terraform.tfvars; then
  read -rp "Email for alarm notifications: " EMAIL
  echo "alert_email = \"$EMAIL\"" >> terraform.tfvars
fi

terraform init -backend-config="bucket=$BUCKET"
terraform apply

INSTANCE=$(terraform output -raw instance_id)
OIDC="arn:aws:iam::$ACCOUNT:oidc-provider/token.actions.githubusercontent.com"
aws iam get-open-id-connect-provider --open-id-connect-provider-arn "$OIDC" >/dev/null 2>&1 ||
  aws iam create-open-id-connect-provider \
    --url https://token.actions.githubusercontent.com --client-id-list sts.amazonaws.com >/dev/null

# The owner and repository IDs belong to Nawaz79/devops-project.
TRUST=$(cat <<JSON
{"Version":"2012-10-17","Statement":[{"Effect":"Allow",
"Principal":{"Federated":"$OIDC"},"Action":"sts:AssumeRoleWithWebIdentity",
"Condition":{"StringEquals":{
"token.actions.githubusercontent.com:aud":"sts.amazonaws.com",
"token.actions.githubusercontent.com:sub":"repo:Nawaz79@273934902/devops-project@1468810957:ref:refs/heads/main"}}}]}
JSON
)
POLICY=$(cat <<JSON
{"Version":"2012-10-17","Statement":[
{"Effect":"Allow","Action":["ecr:GetAuthorizationToken","ssm:GetCommandInvocation"],"Resource":"*"},
{"Effect":"Allow","Action":["ecr:BatchCheckLayerAvailability","ecr:InitiateLayerUpload","ecr:UploadLayerPart","ecr:CompleteLayerUpload","ecr:PutImage","ecr:BatchGetImage"],
"Resource":"arn:aws:ecr:$AWS_REGION:$ACCOUNT:repository/devops-flask"},
{"Effect":"Allow","Action":"ssm:SendCommand","Resource":[
"arn:aws:ec2:$AWS_REGION:$ACCOUNT:instance/$INSTANCE",
"arn:aws:ssm:$AWS_REGION::document/AWS-RunShellScript"]}]}
JSON
)
aws iam get-role --role-name github-deploy >/dev/null 2>&1 ||
  aws iam create-role --role-name github-deploy --assume-role-policy-document "$TRUST" >/dev/null
aws iam put-role-policy --role-name github-deploy --policy-name deploy --policy-document "$POLICY"

cat <<OUT

Set these GitHub repository variables:
  AWS_DEPLOY_ENABLED   true
  AWS_REGION           $AWS_REGION
  AWS_ACCOUNT_ID       $ACCOUNT
  AWS_GITHUB_ROLE_ARN  arn:aws:iam::$ACCOUNT:role/github-deploy
  ECR_REPOSITORY       devops-flask
  EC2_INSTANCE_ID      $INSTANCE

Application URL: $(terraform output -raw application_url)
OUT
