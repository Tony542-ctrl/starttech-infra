# StartTech — Operations Runbook

## Table of Contents

1. [Common Operations](#common-operations)
2. [Troubleshooting](#troubleshooting)
3. [Incident Response](#incident-response)
4. [Maintenance Procedures](#maintenance-procedures)

---

## Common Operations

### Deploy New Backend Version

```bash
# Via CI/CD (preferred)
# Push changes to backend/ on main branch — pipeline triggers automatically.

# Manual deployment
ECR_REPO=starttech-backend \
ASG_NAME=starttech-backend-asg \
AWS_REGION=us-east-1 \
./scripts/deploy-backend.sh
```

### Deploy Frontend Update

```bash
# Via CI/CD (preferred)
# Push changes to frontend/ on main branch — pipeline triggers automatically.

# Manual deployment
S3_BUCKET=starttech-frontend-xxx \
CLOUDFRONT_DIST_ID=EXXXXXXXXXX \
API_URL=http://alb-dns.amazonaws.com \
./scripts/deploy-frontend.sh
```

### Rollback Backend

```bash
# List available image tags
ECR_REPO=starttech-backend \
ASG_NAME=starttech-backend-asg \
./scripts/rollback.sh

# Rollback to specific version
ECR_REPO=starttech-backend \
ASG_NAME=starttech-backend-asg \
./scripts/rollback.sh <image-tag>
```

### Check Service Health

```bash
ALB_URL=http://alb-dns.amazonaws.com \
CLOUDFRONT_URL=https://dxxxx.cloudfront.net \
./scripts/health-check.sh
```

### Scale Backend Manually

```bash
# Increase capacity
aws autoscaling set-desired-capacity \
  --auto-scaling-group-name starttech-backend-asg \
  --desired-capacity 4

# Check current state
aws autoscaling describe-auto-scaling-groups \
  --auto-scaling-group-names starttech-backend-asg \
  --query 'AutoScalingGroups[0].{Desired:DesiredCapacity,Min:MinSize,Max:MaxSize,Running:Instances[?LifecycleState==`InService`] | length(@)}'
```

### SSH into Backend Instance (via SSM)

```bash
# List instances
aws ec2 describe-instances \
  --filters "Name=tag:Name,Values=starttech-backend" "Name=instance-state-name,Values=running" \
  --query 'Reservations[].Instances[].{ID:InstanceId,AZ:Placement.AvailabilityZone,State:State.Name}' \
  --output table

# Connect via Session Manager (no SSH key needed)
aws ssm start-session --target <instance-id>
```

---

## Troubleshooting

### Backend Returns 5xx Errors

**Symptoms**: ALB returns HTTP 502/503/504 errors.

**Investigation Steps**:

1. **Check target health**:
   ```bash
   aws elbv2 describe-target-health \
     --target-group-arn <target-group-arn>
   ```

2. **Check CloudWatch Logs**:
   ```
   Log Group: /starttech/backend/application
   Query: filter @message like /error|ERROR|panic/
          | sort @timestamp desc | limit 50
   ```

3. **Check instance status**:
   ```bash
   aws autoscaling describe-auto-scaling-groups \
     --auto-scaling-group-names starttech-backend-asg \
     --query 'AutoScalingGroups[0].Instances[*].{ID:InstanceId,Health:HealthStatus,State:LifecycleState}'
   ```

4. **Check Docker container on instance** (via SSM):
   ```bash
   docker ps -a
   docker logs starttech-backend --tail 100
   ```

**Common Causes**:
- Container crashed: Check `docker logs`
- Redis connection failed: Verify security group rules
- MongoDB Atlas unreachable: Check NAT Gateway and Atlas IP whitelist
- Out of memory: Check instance metrics, consider larger instance type

### CloudFront Returns 403/404

**Symptoms**: Frontend not loading, CloudFront returns error pages.

**Investigation Steps**:

1. **Check S3 bucket contents**:
   ```bash
   aws s3 ls s3://starttech-frontend-xxx/ --recursive | head -20
   ```

2. **Verify OAC configuration**:
   ```bash
   aws cloudfront get-distribution-config --id EXXXXXXXXXX \
     --query 'DistributionConfig.Origins.Items[0]'
   ```

3. **Check bucket policy** allows CloudFront OAC access

4. **Check CloudFront error response configuration** for SPA routing

### Redis Connection Issues

**Symptoms**: Cache endpoints return unhealthy, high latency.

1. **Check ElastiCache status**:
   ```bash
   aws elasticache describe-cache-clusters \
     --cache-cluster-id starttech-redis \
     --show-cache-node-info
   ```

2. **Check security group** allows port 6379 from backend SG

3. **Check Redis metrics**: Memory usage > 80% triggers eviction

### High CPU / Auto-Scaling Issues

1. **Check current scaling activities**:
   ```bash
   aws autoscaling describe-scaling-activities \
     --auto-scaling-group-name starttech-backend-asg \
     --max-items 10
   ```

2. **Check scaling policies**:
   ```bash
   aws autoscaling describe-policies \
     --auto-scaling-group-name starttech-backend-asg
   ```

3. **If stuck at max capacity**: Increase `asg_max` in Terraform and apply

---

## Incident Response

### Severity Levels

| Level | Description | Response Time | Example |
|-------|-------------|---------------|---------|
| SEV-1 | Full outage | 15 minutes | ALB down, all instances unhealthy |
| SEV-2 | Degraded | 30 minutes | High error rate, some hosts unhealthy |
| SEV-3 | Minor | 4 hours | High latency, cache misses |
| SEV-4 | Informational | 24 hours | Deployment notification |

### SEV-1: Full Outage Procedure

1. **Verify**: Confirm outage via health check script
2. **Communicate**: Notify stakeholders
3. **Diagnose**: Check ALB, ASG, instances, CloudWatch
4. **Mitigate**:
   - Rollback to last known good version
   - Scale up if capacity issue
   - Check AWS service health dashboard
5. **Resolve**: Fix root cause
6. **Post-mortem**: Document timeline, root cause, prevention

### Emergency Rollback

```bash
# 1. Rollback backend (fastest recovery)
ECR_REPO=starttech-backend ASG_NAME=starttech-backend-asg \
./scripts/rollback.sh <last-good-tag>

# 2. If frontend is broken, deploy previous S3 version
aws s3 sync s3://starttech-frontend-xxx/ build-backup/ --delete
# (S3 versioning enables object-level rollback)
```

---

## Maintenance Procedures

### Update EC2 AMI

1. Update `data.aws_ami` filter in compute module if needed
2. Run `terraform plan` to see instance changes
3. Apply during maintenance window
4. ASG instance refresh will roll out new AMI

### Rotate AWS Credentials

1. Create new IAM access key in AWS Console
2. Update GitHub Actions secrets in both repositories
3. Delete old access key after confirming pipelines work

### MongoDB Atlas Maintenance

1. Check Atlas maintenance schedule
2. Ensure NAT Gateway IP is whitelisted
3. Verify connection string in Terraform variables and GitHub secrets

### Redis Maintenance

1. ElastiCache maintenance is managed by AWS
2. Check maintenance window: `aws elasticache describe-cache-clusters`
3. Snapshots are retained for 1 day

### Certificate Management

If using custom domain with HTTPS:
1. Request ACM certificate for domain
2. Add HTTPS listener on ALB
3. Update CloudFront to use custom domain + ACM cert

### Cost Monitoring

Check monthly estimates:
```bash
# Current month cost
aws ce get-cost-and-usage \
  --time-period Start=$(date -u +%Y-%m-01),End=$(date -u +%Y-%m-%d) \
  --granularity MONTHLY \
  --metrics BlendedCost \
  --filter '{"Tags":{"Key":"Project","Values":["starttech"]}}'
```

**Expected Monthly Costs** (us-east-1, minimal config):
| Service | Estimated Cost |
|---------|---------------|
| EC2 (2x t3.micro) | ~$15 |
| ALB | ~$16 |
| NAT Gateway | ~$32 |
| ElastiCache (t3.micro) | ~$12 |
| CloudFront | ~$1-5 |
| S3 | < $1 |
| ECR | < $1 |
| CloudWatch | ~$3-5 |
| **Total** | **~$80-85/month** |
