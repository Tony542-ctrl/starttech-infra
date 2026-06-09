# ------------------------------------------------------------------------------
# StartTech Infrastructure — Root Outputs
# Key values needed by CI/CD pipelines and application configuration.
# ------------------------------------------------------------------------------

# --- Networking ---
output "vpc_id" {
  description = "ID of the VPC"
  value       = module.networking.vpc_id
}

output "nat_gateway_ip" {
  description = "Public IP of the NAT Gateway (whitelist in MongoDB Atlas)"
  value       = module.networking.nat_gateway_ip
}

# --- Compute ---
output "alb_dns_name" {
  description = "DNS name of the Application Load Balancer"
  value       = module.compute.alb_dns_name
}

output "ecr_repository_url" {
  description = "ECR repository URL for backend images"
  value       = module.compute.ecr_repository_url
}

output "asg_name" {
  description = "Name of the Auto Scaling Group"
  value       = module.compute.asg_name
}

output "launch_template_id" {
  description = "ID of the EC2 Launch Template"
  value       = module.compute.launch_template_id
}

# --- Storage ---
output "frontend_bucket_name" {
  description = "S3 bucket name for frontend deployment"
  value       = module.storage.frontend_bucket_name
}

output "cloudfront_distribution_id" {
  description = "CloudFront distribution ID (for cache invalidation)"
  value       = module.storage.cloudfront_distribution_id
}

output "cloudfront_domain_name" {
  description = "CloudFront domain name (frontend URL)"
  value       = module.storage.cloudfront_domain_name
}

output "redis_endpoint" {
  description = "Redis cluster endpoint"
  value       = module.storage.redis_connection_string
}

# --- Monitoring ---
output "backend_log_group" {
  description = "CloudWatch Log Group for backend application"
  value       = module.monitoring.backend_log_group_name
}

output "ec2_instance_profile" {
  description = "EC2 instance profile name"
  value       = module.monitoring.ec2_instance_profile_name
}
