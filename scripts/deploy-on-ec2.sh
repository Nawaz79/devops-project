#!/usr/bin/env bash
set -euo pipefail

: "${AWS_REGION:?AWS_REGION is required}"
: "${AWS_ACCOUNT_ID:?AWS_ACCOUNT_ID is required}"
: "${ECR_REPOSITORY:?ECR_REPOSITORY is required}"
: "${IMAGE_TAG:?IMAGE_TAG is required}"

APP_DIR="/opt/devops-project"
ECR_IMAGE="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com/${ECR_REPOSITORY}:${IMAGE_TAG}"

mkdir -p "${APP_DIR}/app"
cd "${APP_DIR}"

aws ecr get-login-password --region "${AWS_REGION}" \
  | docker login --username AWS --password-stdin \
    "${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

# Runtime configuration is stored in SSM Parameter Store as SecureString.
get_parameter() {
  aws ssm get-parameter \
    --name "/devops-flask/dev/${1}" \
    --with-decryption \
    --query 'Parameter.Value' \
    --output text
}

export POSTGRES_HOST="$(get_parameter POSTGRES_HOST)"
export POSTGRES_DB="$(get_parameter POSTGRES_DB)"
export POSTGRES_USER="$(get_parameter POSTGRES_USER)"
export POSTGRES_PASSWORD="$(get_parameter POSTGRES_PASSWORD)"
export ECR_IMAGE

cat > .env <<EOF
POSTGRES_HOST=${POSTGRES_HOST}
POSTGRES_DB=${POSTGRES_DB}
POSTGRES_USER=${POSTGRES_USER}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
ECR_IMAGE=${ECR_IMAGE}
EOF
chmod 600 .env

# Create the table in RDS. The SQL is safe to run on every deployment.
PGPASSWORD="${POSTGRES_PASSWORD}" docker run --rm -e PGPASSWORD \
  -v "${APP_DIR}/init.sql:/init.sql:ro" postgres:17 \
  psql -h "${POSTGRES_HOST}" -U "${POSTGRES_USER}" -d "${POSTGRES_DB}" \
  -v ON_ERROR_STOP=1 -f /init.sql

cat > compose.yaml <<'EOF'
services:
  app:
    image: ${ECR_IMAGE}
    container_name: devops-compose-app
    ports:
      - "80:5000"
    environment:
      POSTGRES_HOST: ${POSTGRES_HOST}
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    restart: unless-stopped
EOF

docker compose pull app
docker compose up -d --remove-orphans
docker image prune -f
curl --fail --retry 12 --retry-delay 5 --retry-all-errors http://localhost/db-health
