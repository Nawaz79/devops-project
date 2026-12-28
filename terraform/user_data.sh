#!/bin/bash
set -euxo pipefail
dnf update -y
dnf install -y docker awscli
systemctl enable --now docker
usermod -aG docker ec2-user
mkdir -p /opt/devops-project
chown ec2-user:ec2-user /opt/devops-project
