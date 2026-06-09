# StartTech — System Architecture

## High-Level Architecture

```
                        ┌─────────────────────────────────┐
                        │          CloudFront CDN          │
                        │    (Global Content Delivery)     │
                        └──────────────┬──────────────────┘
                                       │
                        ┌──────────────▼──────────────────┐
                        │          S3 Bucket               │
                        │    (React Static Assets)         │
                        │    - OAC access only             │
                        │    - Versioning enabled          │
                        └─────────────────────────────────┘

    ┌───────────────────────────────────────────────────────────────┐
    │                         VPC (10.0.0.0/16)                     │
    │                                                               │
    │   ┌─── Public Subnets ──────────────────────────────────┐    │
    │   │                                                      │    │
    │   │   ┌──────────────────────────────────────────────┐   │    │
    │   │   │       Application Load Balancer (ALB)        │   │    │
    │   │   │   - HTTP:80 listener                         │   │    │
    │   │   │   - Health check: GET /health                │   │    │
    │   │   │   - Cross-zone load balancing                │   │    │
    │   │   └───────────────┬──────────────────────────────┘   │    │
    │   │                   │                                  │    │
    │   │   ┌───────────────┤  NAT Gateway                     │    │
    │   │   │               │  (outbound internet for EC2)     │    │
    │   │   │               │                                  │    │
    │   └───┼───────────────┼──────────────────────────────────┘    │
    │       │               │                                       │
    │   ┌───┼── Private Subnets ───────────────────────────────┐    │
    │   │   │               │                                  │    │
    │   │   │   ┌───────────▼──────────────────────────────┐   │    │
    │   │   │   │     Auto Scaling Group (ASG)             │   │    │
    │   │   │   │                                          │   │    │
    │   │   │   │   ┌──────────┐     ┌──────────┐         │   │    │
    │   │   │   │   │  EC2     │     │  EC2     │         │   │    │
    │   │   │   │   │  (Go API)│     │  (Go API)│   ...   │   │    │
    │   │   │   │   │  :8080   │     │  :8080   │         │   │    │
    │   │   │   │   └────┬─────┘     └────┬─────┘         │   │    │
    │   │   │   │        │                │                │   │    │
    │   │   │   └────────┼────────────────┼────────────────┘   │    │
    │   │   │            │                │                    │    │
    │   │   │   ┌────────▼────────────────▼────────────────┐   │    │
    │   │   │   │        ElastiCache Redis                 │   │    │
    │   │   │   │   - cache.t3.micro                       │   │    │
    │   │   │   │   - LRU eviction                         │   │    │
    │   │   │   │   - Port 6379                            │   │    │
    │   │   │   └──────────────────────────────────────────┘   │    │
    │   │   │                                                  │    │
    │   └───┼──────────────────────────────────────────────────┘    │
    │       │                                                       │
    └───────┼───────────────────────────────────────────────────────┘
            │
            │  (via NAT Gateway + Internet)
            │
    ┌───────▼───────────────────────────┐
    │       MongoDB Atlas               │
    │   - Free M0 tier                  │
    │   - IP whitelisted (NAT GW IP)    │
    │   - TLS encrypted                 │
    └───────────────────────────────────┘
```

## Network Architecture

### CIDR Allocation

| Subnet | CIDR | Type | AZ |
|--------|------|------|----|
| Public-1 | 10.0.0.0/20 | Public | us-east-1a |
| Public-2 | 10.0.16.0/20 | Public | us-east-1b |
| Private-1 | 10.0.32.0/20 | Private | us-east-1a |
| Private-2 | 10.0.48.0/20 | Private | us-east-1b |

### Security Groups

```
Internet → [ALB SG: 80,443 from 0.0.0.0/0]
               │
               ▼
         [Backend SG: 8080 from ALB SG only]
               │
               ▼
         [Redis SG: 6379 from Backend SG only]
```

## CI/CD Architecture

```
┌──────────────┐     ┌──────────────────┐     ┌──────────────────┐
│   Developer  │────▶│  GitHub (Push)   │────▶│  GitHub Actions  │
│   Commit     │     │  main branch     │     │  Workflow        │
└──────────────┘     └──────────────────┘     └────────┬─────────┘
                                                       │
                     ┌─────────────────────────────────┼─────────────────────┐
                     │                                 │                     │
              ┌──────▼──────┐                   ┌──────▼──────┐       ┌──────▼──────┐
              │  Frontend   │                   │  Backend    │       │  Infra      │
              │  Pipeline   │                   │  Pipeline   │       │  Pipeline   │
              └──────┬──────┘                   └──────┬──────┘       └──────┬──────┘
                     │                                 │                     │
              ┌──────▼──────┐                   ┌──────▼──────┐       ┌──────▼──────┐
              │ npm ci      │                   │ go test     │       │ tf init     │
              │ npm test    │                   │ go vet      │       │ tf validate │
              │ npm audit   │                   │ staticcheck │       │ tf plan     │
              │ npm build   │                   │ govulncheck │       │             │
              └──────┬──────┘                   └──────┬──────┘       └──────┬──────┘
                     │                                 │                     │
              ┌──────▼──────┐                   ┌──────▼──────┐       ┌──────▼──────┐
              │ S3 Sync     │                   │ Docker Build│       │ tf apply    │
              │ CF Invalidate│                  │ Trivy Scan  │       │ (approval)  │
              │ Smoke Test  │                   │ ECR Push    │       │             │
              └─────────────┘                   └──────┬──────┘       └─────────────┘
                                                       │
                                                ┌──────▼──────┐
                                                │ ASG Refresh │
                                                │ Health Check│
                                                └─────────────┘
```

## Data Flow

1. **User Request**: Browser → CloudFront → S3 (static React app)
2. **API Request**: React App → ALB → EC2 (Golang API)
3. **Cache Lookup**: Golang API → ElastiCache Redis
4. **Database Query**: Golang API → MongoDB Atlas (via NAT Gateway)
5. **Logging**: EC2 CloudWatch Agent → CloudWatch Logs
6. **Monitoring**: CloudWatch Metrics → Alarms → SNS (optional)

## Auto-Scaling Strategy

| Metric | Target | Scale Out | Scale In | Cooldown |
|--------|--------|-----------|----------|----------|
| CPU Utilization | 70% | Add instance | Remove instance | 300s |
| ALB Request Count | 1000 req/target | Add instance | Remove instance | 300s |

**Scaling Bounds:**
- Minimum: 1 instance
- Maximum: 4 instances
- Desired: 2 instances

## Deployment Strategy

**Rolling Update** via ASG Instance Refresh:
- Minimum healthy percentage: 50%
- Instance warmup: 120 seconds
- Automatic rollback on failure

## Monitoring Strategy

| Layer | Tool | What's Monitored |
|-------|------|-----------------|
| Application | CloudWatch Logs | Request logs, errors, response times |
| Infrastructure | CloudWatch Metrics | CPU, memory, network, disk |
| Load Balancer | CloudWatch ALB Metrics | Request count, latency, error rates |
| Cache | CloudWatch ElastiCache | Hit rate, memory, connections |
| CDN | CloudWatch CloudFront | Requests, error rate, bandwidth |
| Alerts | CloudWatch Alarms | CPU > 80%, 5xx > 10, unhealthy hosts |

## Security Architecture

| Control | Implementation |
|---------|---------------|
| Network Isolation | Private subnets for EC2 and Redis |
| Load Balancer | ALB as single entry point |
| Content Delivery | CloudFront OAC (no direct S3 access) |
| IAM | Least-privilege roles for EC2 |
| Secrets | GitHub Actions secrets, Terraform sensitive vars |
| Container | Non-root user, multi-stage build, image scanning |
| Dependencies | npm audit, govulncheck, Trivy |
| Database | MongoDB Atlas with IP whitelisting + TLS |
| Redis | Security group restricted to backend only |
