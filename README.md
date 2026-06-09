# StartTech Infrastructure

Infrastructure as Code (IaC) for the StartTech full-stack application using Terraform and AWS.

## Architecture Overview

| Component | AWS Service | Purpose |
|-----------|-------------|---------|
| Frontend CDN | CloudFront + S3 | Static React app hosting with global CDN |
| Backend API | EC2 (ASG) + ALB | Golang API with auto-scaling and load balancing |
| Cache | ElastiCache Redis | Session storage and application caching |
| Database | MongoDB Atlas | Data persistence (external) |
| Container Registry | ECR | Docker image storage for backend |
| Monitoring | CloudWatch | Logs, metrics, dashboards, and alarms |
| Networking | VPC | Isolated network with public/private subnets |

## Prerequisites

- [Terraform](https://terraform.io) >= 1.5.0
- [AWS CLI](https://aws.amazon.com/cli/) v2 configured with credentials
- AWS account with appropriate permissions
- MongoDB Atlas account (free M0 tier)

## Repository Structure

```
starttech-infra/
├── .github/workflows/
│   └── infrastructure-deploy.yml    # CI/CD pipeline for Terraform
├── terraform/
│   ├── main.tf                      # Root module composition
│   ├── variables.tf                 # Input variables
│   ├── outputs.tf                   # Output values
│   ├── providers.tf                 # AWS provider config
│   ├── backend.tf                   # Remote state backend (template)
│   ├── terraform.tfvars.example     # Example variable values
│   └── modules/
│       ├── networking/              # VPC, subnets, security groups
│       ├── compute/                 # ALB, ASG, Launch Template, ECR
│       ├── storage/                 # S3, CloudFront, ElastiCache
│       └── monitoring/              # CloudWatch, IAM roles
├── scripts/
│   └── deploy-infrastructure.sh     # Terraform wrapper script
├── monitoring/
│   ├── cloudwatch-dashboard.json    # Dashboard widget definitions
│   ├── alarm-definitions.json       # Alarm configurations
│   └── log-insights-queries.txt     # Useful CW Logs Insights queries
└── README.md
```

## Quick Start

### 1. Clone and Configure

```bash
git clone <repository-url>
cd starttech-infra/terraform

# Copy and edit the example variables
cp terraform.tfvars.example terraform.tfvars
# Edit terraform.tfvars with your values
```

### 2. Deploy Infrastructure

```bash
# Using the wrapper script
cd starttech-infra
./scripts/deploy-infrastructure.sh plan    # Preview changes
./scripts/deploy-infrastructure.sh apply   # Apply changes

# Or manually with Terraform
cd terraform
terraform init
terraform plan
terraform apply
```

### 3. Note the Outputs

After deployment, Terraform outputs critical values needed by the application CI/CD:

```
alb_dns_name               = "starttech-alb-xxxx.us-east-1.elb.amazonaws.com"
ecr_repository_url         = "123456789.dkr.ecr.us-east-1.amazonaws.com/starttech-backend"
frontend_bucket_name       = "starttech-frontend-123456789"
cloudfront_distribution_id = "EXXXXXXXXXX"
cloudfront_domain_name     = "dxxxxxxx.cloudfront.net"
redis_endpoint             = "starttech-redis.xxxxxx.cache.amazonaws.com:6379"
```

## GitHub Actions Secrets

Configure these secrets in the **starttech-infra** repository:

| Secret | Description |
|--------|-------------|
| `AWS_ACCESS_KEY_ID` | AWS IAM access key |
| `AWS_SECRET_ACCESS_KEY` | AWS IAM secret key |
| `AWS_REGION` | AWS region (e.g., `us-east-1`) |
| `MONGODB_URI` | MongoDB Atlas connection string |

## Terraform Modules

### Networking
- VPC with 2 public + 2 private subnets across 2 AZs
- Internet Gateway and NAT Gateway
- Security groups for ALB, EC2, and Redis (least-privilege)

### Compute
- Application Load Balancer with health-checked target group
- Launch Template with user data for Docker + CloudWatch Agent
- Auto Scaling Group (min: 1, max: 4, target CPU: 70%)
- ECR repository with lifecycle policy (keep last 10 images)

### Storage
- S3 bucket with versioning and CloudFront OAC (no public access)
- CloudFront distribution with SPA routing (404 → index.html)
- ElastiCache Redis 7.0 with LRU eviction policy

### Monitoring
- CloudWatch Log Groups for application and infrastructure logs
- IAM role with least-privilege policies (CloudWatch, ECR, SSM)
- 6 CloudWatch Alarms (CPU, 5xx, unhealthy hosts, latency, Redis)
- Dashboard with 12 widgets covering all services

## Destroying Infrastructure

```bash
./scripts/deploy-infrastructure.sh destroy
```

## Security

- All EC2 instances run in private subnets
- ALB is the only public-facing component
- S3 bucket has no public access (served via CloudFront OAC)
- Redis is only accessible from EC2 security group
- IAM follows least-privilege principle
- Secrets are managed via GitHub Actions secrets and Terraform variables

## License

Proprietary — StartTech Inc.
