#!/bin/bash
set -euo pipefail

# ------------------------------------------------------------------------------
# EC2 Instance User Data — StartTech Backend
# Installs Docker, CloudWatch Agent, pulls and runs the backend container.
# ------------------------------------------------------------------------------

# Log user data execution
exec > >(tee /var/log/user-data.log) 2>&1
echo "=== StartTech Backend User Data - $(date) ==="

# --- Install Docker ---
echo "Installing Docker..."
dnf update -y
dnf install -y docker aws-cli jq
systemctl enable docker
systemctl start docker

# --- Install CloudWatch Agent ---
echo "Installing CloudWatch Agent..."
dnf install -y amazon-cloudwatch-agent

# --- Configure CloudWatch Agent ---
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<'CWCONFIG'
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "root"
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/starttech/app.log",
            "log_group_name": "${log_group}",
            "log_stream_name": "{instance_id}/application",
            "retention_in_days": 30
          },
          {
            "file_path": "/var/log/user-data.log",
            "log_group_name": "${log_group}",
            "log_stream_name": "{instance_id}/user-data",
            "retention_in_days": 7
          }
        ]
      }
    }
  },
  "metrics": {
    "namespace": "${project_name}/Backend",
    "metrics_collected": {
      "mem": {
        "measurement": ["mem_used_percent"]
      },
      "disk": {
        "measurement": ["used_percent"],
        "resources": ["/"]
      }
    },
    "append_dimensions": {
      "InstanceId": "$${aws:InstanceId}",
      "AutoScalingGroupName": "$${aws:AutoScalingGroupName}"
    }
  }
}
CWCONFIG

# Start CloudWatch Agent
/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -s \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json

# --- Create log directory ---
mkdir -p /var/log/starttech

# --- Authenticate with ECR ---
echo "Logging into ECR..."
aws ecr get-login-password --region ${aws_region} | \
  docker login --username AWS --password-stdin ${ecr_repo_url}

# --- Pull and Run Backend Container ---
echo "Pulling image: ${ecr_repo_url}:${image_tag}"
docker pull ${ecr_repo_url}:${image_tag}

echo "Starting backend container..."
docker run -d \
  --name starttech-backend \
  --restart unless-stopped \
  -p ${app_port}:${app_port} \
  -v /var/log/starttech:/var/log/starttech \
  -e PORT=${app_port} \
  -e ENVIRONMENT=${environment} \
  -e REDIS_URL=${redis_endpoint} \
  -e MONGODB_URI=${mongodb_uri} \
  -e LOG_FILE=/var/log/starttech/app.log \
  ${ecr_repo_url}:${image_tag}

echo "=== User Data Complete - $(date) ==="
