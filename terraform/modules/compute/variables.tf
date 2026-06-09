# ------------------------------------------------------------------------------
# Compute Module — Variables
# ------------------------------------------------------------------------------

variable "project_name" {
  description = "Project name used for resource naming"
  type        = string
}

variable "aws_region" {
  description = "AWS region for ECR login"
  type        = string
}

variable "environment" {
  description = "Deployment environment (dev, staging, prod)"
  type        = string
  default     = "prod"
}

variable "vpc_id" {
  description = "VPC ID for the target group"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for ALB placement"
  type        = list(string)
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EC2 instances"
  type        = list(string)
}

variable "alb_security_group_id" {
  description = "Security group ID for the ALB"
  type        = string
}

variable "backend_security_group_id" {
  description = "Security group ID for backend EC2 instances"
  type        = string
}

variable "instance_profile_arn" {
  description = "IAM instance profile ARN for EC2 instances"
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type for backend servers"
  type        = string
  default     = "t3.micro"
}

variable "app_port" {
  description = "Application port"
  type        = number
  default     = 8080
}

variable "image_tag" {
  description = "Docker image tag to deploy"
  type        = string
  default     = "latest"
}

variable "redis_endpoint" {
  description = "Redis ElastiCache endpoint URL"
  type        = string
  default     = ""
}

variable "mongodb_uri" {
  description = "MongoDB connection URI"
  type        = string
  default     = ""
  sensitive   = true
}

variable "log_group_name" {
  description = "CloudWatch Log Group name for application logs"
  type        = string
}

variable "asg_min" {
  description = "Minimum number of instances in ASG"
  type        = number
  default     = 1
}

variable "asg_max" {
  description = "Maximum number of instances in ASG"
  type        = number
  default     = 4
}

variable "asg_desired" {
  description = "Desired number of instances in ASG"
  type        = number
  default     = 2
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}
