#!/bin/bash
set -euxo pipefail
dnf update -y
dnf install -y docker amazon-cloudwatch-agent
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

# Send memory and disk usage to CloudWatch.
cat > /opt/aws/amazon-cloudwatch-agent/etc/config.json <<'EOF'
{
  "metrics": {
    "namespace": "CWAgent",
    "append_dimensions": { "InstanceId": "${aws:InstanceId}" },
    "aggregation_dimensions": [["InstanceId"]],
    "metrics_collected": {
      "mem": { "measurement": ["mem_used_percent"] },
      "disk": { "measurement": ["used_percent"], "resources": ["/"] }
    }
  }
}
EOF
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config -m ec2 -s -c file:/opt/aws/amazon-cloudwatch-agent/etc/config.json
