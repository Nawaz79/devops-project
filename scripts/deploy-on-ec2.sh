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

export POSTGRES_DB="$(get_parameter POSTGRES_DB)"
export POSTGRES_USER="$(get_parameter POSTGRES_USER)"
export POSTGRES_PASSWORD="$(get_parameter POSTGRES_PASSWORD)"
export ECR_IMAGE

cat > .env <<EOF
POSTGRES_DB=${POSTGRES_DB}
POSTGRES_USER=${POSTGRES_USER}
POSTGRES_PASSWORD=${POSTGRES_PASSWORD}
ECR_IMAGE=${ECR_IMAGE}
EOF
chmod 600 .env

# The SQL initialization script is maintained in the repository and copied by SSM command.
cat > compose.yaml <<'EOF'
services:
  app:
    image: ${ECR_IMAGE}
    container_name: devops-compose-app
    ports:
      - "80:5000"
    environment:
      POSTGRES_HOST: db
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    depends_on:
      db:
        condition: service_healthy
    restart: unless-stopped
  db:
    image: postgres:17
    container_name: devops-postgres
    environment:
      POSTGRES_DB: ${POSTGRES_DB}
      POSTGRES_USER: ${POSTGRES_USER}
      POSTGRES_PASSWORD: ${POSTGRES_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
      - ./init.sql:/docker-entrypoint-initdb.d/001-init.sql:ro
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $${POSTGRES_USER} -d $${POSTGRES_DB}"]
      interval: 10s
      timeout: 5s
      retries: 5
    restart: unless-stopped
volumes:
  postgres_data:
EOF

docker compose pull app
docker compose up -d
docker image prune -f
curl --fail --retry 12 --retry-delay 5 --retry-all-errors http://localhost/health
