#!/usr/bin/env bash
set -euo pipefail
if [[ ! -f .env ]]; then
  cp .env.example .env
  echo "Created .env. Edit it and set a strong POSTGRES_PASSWORD before starting."
  exit 0
fi
docker compose up -d --build
echo "Application: http://localhost:5002"
