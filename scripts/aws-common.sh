# Shared setup for aws-up.sh and aws-down.sh. Run these in AWS CloudShell.
export AWS_REGION=ap-south-1 AWS_DEFAULT_REGION=ap-south-1
export TF_DATA_DIR=/tmp/tf-devops-flask
cd "$(dirname "${BASH_SOURCE[0]}")/../terraform"

if ! command -v terraform >/dev/null; then
  sudo dnf install -y dnf-plugins-core
  sudo dnf config-manager --add-repo https://rpm.releases.hashicorp.com/AmazonLinux/hashicorp.repo
  sudo dnf install -y terraform
fi

ACCOUNT=$(aws sts get-caller-identity --query Account --output text)
BUCKET="devops-flask-tfstate-$ACCOUNT"
