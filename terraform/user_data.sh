#!/bin/bash
set -euxo pipefail
dnf update -y
dnf install -y docker awscli
systemctl enable --now docker
# Amazon Linux 2023's docker package has no Compose plugin, so install it.
COMPOSE_VERSION=v5.8.1
COMPOSE_URL="https://github.com/docker/compose/releases/download/$COMPOSE_VERSION"
cd /tmp
curl -fsSLO "$COMPOSE_URL/docker-compose-linux-x86_64"
curl -fsSLO "$COMPOSE_URL/docker-compose-linux-x86_64.sha256"
sha256sum -c docker-compose-linux-x86_64.sha256
install -D -m 0755 docker-compose-linux-x86_64 /usr/local/lib/docker/cli-plugins/docker-compose
usermod -aG docker ec2-user
mkdir -p /opt/devops-project
chown ec2-user:ec2-user /opt/devops-project
